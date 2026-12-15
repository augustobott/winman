import Foundation
import AppKit

import Combine

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private var permissionTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    
    public func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu == statusItem?.menu else { return }
        // Single pre-display hook: NSMenu also fires menuWillOpen, which used
        // to trigger a second rebuildMenu() (plus a duplicate browser refresh)
        // for the same open. Consolidating here means each open does exactly
        // one refresh and one rebuild.
        BrowserRouterManager.shared.refreshInstalledBrowsers()
        rebuildMenu()
    }
    public func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        
        let trusted = AccessibilityManager.shared.checkAndPrompt()
        
        // NOTE: Screen Recording permission is requested inside startEngines(),
        // which is only called once Accessibility is confirmed granted.
        // This ensures the two system permission prompts never appear simultaneously.
        
        // Handle sleep/wake cycles which can silently invalidate CGEvent taps
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(handleWakeNotification),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAccessibilityRevoked),
            name: NSNotification.Name("AccessibilityRevoked"),
            object: nil
        )

        if trusted {
            startEngines()
        } else {
            print("[WinMan] Waiting for Accessibility permissions to be granted...")
            // Poll occasionally until granted
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
                if AccessibilityManager.shared.isTrusted {
                    print("[WinMan] Accessibility permission granted!")
                    timer.invalidate()
                    Task { @MainActor [weak self] in
                        self?.permissionTimer = nil
                        self?.startEngines()
                        self?.rebuildMenu()
                    }
                }
            }
        }
    }
    
    @objc private func handleAccessibilityRevoked() {
        print("[WinMan] Accessibility revoked! Stopping engines...")
        stopEngines()
        rebuildMenu()
        
        // Start polling so we recover if the user re-grants it in System Settings
        if permissionTimer == nil {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
                if AccessibilityManager.shared.isTrusted {
                    print("[WinMan] Accessibility permission re-granted!")
                    timer.invalidate()
                    Task { @MainActor [weak self] in
                        self?.permissionTimer = nil
                        self?.startEngines()
                        self?.rebuildMenu()
                    }
                }
            }
        }
    }
    
    @objc private func handleWakeNotification() {
        print("[WinMan] System woke from sleep. Restarting engines...")
        // Give the window server a moment to settle before recreating event taps
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.stopEngines()
            if AccessibilityManager.shared.isTrusted {
                self.startEngines()
            }
        }
    }
    
    private func stopEngines() {
        WindowFocusTracker.shared.stop()
        EasyMoveResizeEngine.shared.stop()
        HotkeySnapEngine.shared.stop()
        AltTabEngine.shared.stop()
    }
    
    private func startEngines() {
        cancellables.removeAll()
        WindowFocusTracker.shared.start()
        
        let prefs = PreferencesManager.shared
        EasyMoveResizeEngine.shared.isEnabled = prefs.easyMoveResizeEnabled
        EasyMoveResizeEngine.shared.start()
        
        HotkeySnapEngine.shared.isEnabled = prefs.hotkeySnapEnabled
        HotkeySnapEngine.shared.start()
        
        AltTabEngine.shared.isEnabled = prefs.altTabEnabled
        AltTabEngine.shared.start()
        
        prefs.$easyMoveResizeEnabled.sink { enabled in
            EasyMoveResizeEngine.shared.isEnabled = enabled
        }.store(in: &cancellables)
        
        prefs.$hotkeySnapEnabled.sink { enabled in
            HotkeySnapEngine.shared.isEnabled = enabled
        }.store(in: &cancellables)
        
        prefs.$altTabEnabled.sink { enabled in
            AltTabEngine.shared.isEnabled = enabled
        }.store(in: &cancellables)
        
        prefs.$browserRouterEnabled.dropFirst().sink { [weak self] enabled in
            self?.rebuildMenuDeferred()
            if enabled {
                DispatchQueue.main.async {
                    BrowserRouterManager.shared.promptDefaultBrowserWarningIfNeeded()
                }
            }
        }.store(in: &cancellables)
        
        prefs.$browserRouterDefaultBrowserBundleId.sink { [weak self] _ in
            self?.rebuildMenuDeferred()
        }.store(in: &cancellables)
        
        prefs.$browserRouterBehavior.sink { [weak self] _ in
            self?.rebuildMenuDeferred()
        }.store(in: &cancellables)
        
        // Request Screen Recording permission here — after Accessibility is confirmed granted —
        // so both system prompts never appear simultaneously. Defer by 1s so any Accessibility
        // prompt (or its TCC-triggered relaunch) has fully settled before the next dialog fires.
        if prefs.altTabShowThumbnails && !ScreenRecordingManager.shared.isGranted {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                ScreenRecordingManager.shared.requestIfNeeded()
            }
        }
        
        // Check if WinMan is default browser, deferred so it does not collide with permission prompts
        if prefs.browserRouterEnabled && prefs.browserRouterCheckDefaultOnLaunch {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                BrowserRouterManager.shared.promptDefaultBrowserWarningIfNeeded()
            }
        }
    }
    
    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusBarIcon()
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleIconChanged),
            name: PreferencesManager.iconChangedNotification,
            object: nil
        )
        
        let menu = NSMenu()
        menu.delegate = self
        statusItem?.menu = menu
        rebuildMenu()
    }
    
    @objc private func handleIconChanged() {
        updateStatusBarIcon()
        // Deferred: this notification fires synchronously from a menu item
        // action (icon style selection) while the menu is still tearing down.
        rebuildMenuDeferred()
    }
    
    private func updateStatusBarIcon() {
        guard let button = statusItem?.button else { return }
        let style = PreferencesManager.shared.menuBarIconStyle
        let icon = MenuBarIconManager.shared.icon(for: style)
        button.image = icon
        button.imagePosition = .imageOnly
        button.title = ""
        button.toolTip = "WinMan - Window Manager"
    }
    
    /// Set while a deferred menu rebuild is queued, so multiple requests
    /// within the same run-loop turn coalesce into a single rebuild.
    private var menuRebuildScheduled = false
    
    /// Schedules a menu rebuild on the next run-loop turn.
    ///
    /// Menu item actions (and the Combine sinks and notifications they fire)
    /// must never mutate the menu synchronously while AppKit is still
    /// tearing the menu down after a selection: swapping the item tree
    /// mid-teardown can leave an orphaned, floating menu window on screen
    /// that stays in front of all other content until the status item is
    /// clicked again.
    private func rebuildMenuDeferred() {
        guard !menuRebuildScheduled else { return }
        menuRebuildScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.menuRebuildScheduled = false
            self.rebuildMenu()
        }
    }
    
    private func rebuildMenu() {
        guard let menu = statusItem?.menu else { return }
        menu.removeAllItems()
        
        // Header
        let titleItem = NSMenuItem(title: "WinMan", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        
        // Permission Status — Accessibility
        let isTrusted = AccessibilityManager.shared.isTrusted
        if isTrusted {
            let permItem = NSMenuItem(title: "✓ Accessibility Enabled", action: nil, keyEquivalent: "")
            permItem.isEnabled = false
            menu.addItem(permItem)
        } else {
            let permItem = NSMenuItem(
                title: "⚠️ Accessibility Permission Required...",
                action: #selector(openAccessibilitySettings),
                keyEquivalent: ""
            )
            permItem.target = self
            menu.addItem(permItem)
        }
        
        // Permission Status — Screen Recording (only shown when thumbnails are on)
        if PreferencesManager.shared.altTabShowThumbnails {
            if ScreenRecordingManager.shared.isGranted {
                let srItem = NSMenuItem(title: "✓ Screen Recording Enabled", action: nil, keyEquivalent: "")
                srItem.isEnabled = false
                menu.addItem(srItem)
            } else {
                let srItem = NSMenuItem(
                    title: "⚠️ Screen Recording Required for Thumbnails...",
                    action: #selector(openScreenRecordingSettings),
                    keyEquivalent: ""
                )
                srItem.target = self
                menu.addItem(srItem)
            }
        }
        
        // Status — Default Browser (shown when Browser Router is enabled but WinMan is not default)
        if PreferencesManager.shared.browserRouterEnabled && !BrowserRouterManager.shared.isSystemDefaultBrowser {
            let defaultBrowserItem = NSMenuItem(
                title: "⚠️ WinMan is Not Default Browser...",
                action: #selector(promptDefaultBrowser),
                keyEquivalent: ""
            )
            defaultBrowserItem.target = self
            menu.addItem(defaultBrowserItem)
        }
        
        menu.addItem(NSMenuItem.separator())
        
        // Features toggles
        let prefs = PreferencesManager.shared
        let easyMoveItem = NSMenuItem(
            title: "Easy Move & Resize (\(prefs.shortDisplayString) Drag)",
            action: #selector(toggleEasyMoveResize),
            keyEquivalent: ""
        )
        easyMoveItem.target = self
        easyMoveItem.state = prefs.easyMoveResizeEnabled ? .on : .off
        menu.addItem(easyMoveItem)
        
        // Modifiers Submenu
        let modMenu = NSMenu()
        let p1 = NSMenuItem(title: "⌘ + ⌃ (Cmd + Ctrl)", action: #selector(setPresetCmdCtrl), keyEquivalent: "")
        p1.target = self
        p1.state = (prefs.moveCmd && prefs.moveCtrl && !prefs.moveOpt && !prefs.moveShift) ? .on : .off
        modMenu.addItem(p1)
        
        let p2 = NSMenuItem(title: "⌥ + ⌘ (Option + Cmd)", action: #selector(setPresetOptCmd), keyEquivalent: "")
        p2.target = self
        p2.state = (prefs.moveCmd && !prefs.moveCtrl && prefs.moveOpt && !prefs.moveShift) ? .on : .off
        modMenu.addItem(p2)
        
        let p3 = NSMenuItem(title: "⌃ + ⌥ (Control + Option)", action: #selector(setPresetCtrlOpt), keyEquivalent: "")
        p3.target = self
        p3.state = (!prefs.moveCmd && prefs.moveCtrl && prefs.moveOpt && !prefs.moveShift) ? .on : .off
        modMenu.addItem(p3)
        
        modMenu.addItem(NSMenuItem.separator())
        let customizeItem = NSMenuItem(title: "Configure Modifiers...", action: #selector(openPreferences), keyEquivalent: "")
        customizeItem.target = self
        modMenu.addItem(customizeItem)
        
        let modSubmenuItem = NSMenuItem(title: "  Modifiers: \(prefs.displayString)", action: nil, keyEquivalent: "")
        modSubmenuItem.submenu = modMenu
        menu.addItem(modSubmenuItem)
        
        let hotkeysItem = NSMenuItem(
            title: "Hotkey Snapping (⌃⌥ Keys)",
            action: #selector(toggleHotkeys),
            keyEquivalent: ""
        )
        hotkeysItem.target = self
        hotkeysItem.state = prefs.hotkeySnapEnabled ? .on : .off
        menu.addItem(hotkeysItem)
        
        let altTabItem = NSMenuItem(
            title: "Alt-Tab Switcher (⌥⇥)",
            action: #selector(toggleAltTab),
            keyEquivalent: ""
        )
        altTabItem.target = self
        altTabItem.state = prefs.altTabEnabled ? .on : .off
        menu.addItem(altTabItem)
        
        // Browser Router Submenu
        let isAlwaysPrompt = (prefs.browserRouterBehavior == BrowserPickerBehavior.alwaysPrompt.rawValue)
        let activeBrowserName: String
        if isAlwaysPrompt {
            activeBrowserName = "Picker"
        } else if let b = BrowserRouterManager.shared.installedBrowsers.first(where: { $0.bundleId == prefs.browserRouterDefaultBrowserBundleId }) {
            activeBrowserName = b.name
        } else if let first = BrowserRouterManager.shared.installedBrowsers.first {
            activeBrowserName = first.name
        } else {
            activeBrowserName = "Safari"
        }
        
        let browserItemTitle = prefs.browserRouterEnabled
            ? "Browser Router (\(activeBrowserName))"
            : "Browser Router (Off)"
        let browserItem = NSMenuItem(title: browserItemTitle, action: nil, keyEquivalent: "")
        browserItem.state = prefs.browserRouterEnabled ? .on : .off
        
        let browserRouterMenu = NSMenu()
        
        // 0. Default browser warning if not set
        if !BrowserRouterManager.shared.isSystemDefaultBrowser {
            let warnItem = NSMenuItem(
                title: "⚠️ Not Default Browser (Click to Set)...",
                action: #selector(promptDefaultBrowser),
                keyEquivalent: ""
            )
            warnItem.target = self
            browserRouterMenu.addItem(warnItem)
            browserRouterMenu.addItem(NSMenuItem.separator())
        }
        
        // 1. Installed Browsers
        let installedBrowsers = BrowserRouterManager.shared.installedBrowsers
        if installedBrowsers.isEmpty {
            let emptyItem = NSMenuItem(title: "No Browsers Detected", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            browserRouterMenu.addItem(emptyItem)
        } else {
            for browser in installedBrowsers {
                let bItem = NSMenuItem(
                    title: browser.name,
                    action: #selector(selectPrimaryBrowser(_:)),
                    keyEquivalent: ""
                )
                bItem.target = self
                bItem.representedObject = browser.bundleId
                bItem.image = browser.menuIcon
                bItem.state = (!isAlwaysPrompt && prefs.browserRouterDefaultBrowserBundleId == browser.bundleId) ? .on : .off
                browserRouterMenu.addItem(bItem)
            }
        }
        
        // 2. Always Show Browser Picker
        let pickerItem = NSMenuItem(
            title: "Always Show Browser Picker",
            action: #selector(selectPrimaryBrowser(_:)),
            keyEquivalent: ""
        )
        pickerItem.target = self
        pickerItem.representedObject = "prompt"
        if let icon = NSImage(systemSymbolName: "questionmark.app", accessibilityDescription: "Browser Picker")?.copy() as? NSImage {
            icon.size = NSSize(width: 16, height: 16)
            pickerItem.image = icon
        }
        pickerItem.state = isAlwaysPrompt ? .on : .off
        browserRouterMenu.addItem(pickerItem)
        
        browserRouterMenu.addItem(NSMenuItem.separator())
        
        // 3. Enable Browser Router Toggle
        let enableItem = NSMenuItem(
            title: "Enable Browser Router",
            action: #selector(toggleBrowserRouter),
            keyEquivalent: ""
        )
        enableItem.target = self
        enableItem.state = prefs.browserRouterEnabled ? .on : .off
        browserRouterMenu.addItem(enableItem)
        
        // 4. Open URL from Clipboard
        let clipboardItem = NSMenuItem(
            title: "Open URL from Clipboard...",
            action: #selector(openURLFromClipboard),
            keyEquivalent: ""
        )
        clipboardItem.target = self
        browserRouterMenu.addItem(clipboardItem)
        
        browserRouterMenu.addItem(NSMenuItem.separator())
        
        // 5. Configure Rules & Settings...
        let configRulesItem = NSMenuItem(
            title: "Configure Rules & Settings...",
            action: #selector(openBrowserRouterPreferences),
            keyEquivalent: ""
        )
        configRulesItem.target = self
        browserRouterMenu.addItem(configRulesItem)
        
        browserItem.submenu = browserRouterMenu
        menu.addItem(browserItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quick Actions Submenu
        let actionsItem = NSMenuItem(title: "Window Actions", action: nil, keyEquivalent: "")
        let actionsSubmenu = NSMenu()
        
        for binding in HotkeySnapEngine.shared.bindings {
            let actionItem = NSMenuItem(
                title: "\(binding.action.rawValue) (\(binding.displayString))",
                action: #selector(performMenuAction(_:)),
                keyEquivalent: ""
            )
            actionItem.target = self
            actionItem.representedObject = binding.action
            actionsSubmenu.addItem(actionItem)
        }
        
        actionsItem.submenu = actionsSubmenu
        menu.addItem(actionsItem)
        
        // Menu Bar Icon Submenu
        let iconSubmenu = NSMenu()
        let monoItem = NSMenuItem(title: "Monochrome", action: #selector(setIconMonochrome), keyEquivalent: "")
        monoItem.target = self
        monoItem.state = (prefs.menuBarIconStyle == .monochrome) ? .on : .off
        iconSubmenu.addItem(monoItem)
        
        let colorItem = NSMenuItem(title: "Vibrant Color", action: #selector(setIconColor), keyEquivalent: "")
        colorItem.target = self
        colorItem.state = (prefs.menuBarIconStyle == .color) ? .on : .off
        iconSubmenu.addItem(colorItem)
        
        let iconMenuItem = NSMenuItem(title: "Menu Bar Icon", action: nil, keyEquivalent: "")
        iconMenuItem.submenu = iconSubmenu
        menu.addItem(iconMenuItem)
        
        // Preferences Window
        let prefItem = NSMenuItem(
            title: "Preferences...",
            action: #selector(openPreferences),
            keyEquivalent: ","
        )
        prefItem.target = self
        menu.addItem(prefItem)
        
        // Shortcuts Guide
        let guideItem = NSMenuItem(
            title: "Shortcuts & Mouse Gestures...",
            action: #selector(showShortcutsGuide),
            keyEquivalent: ""
        )
        guideItem.target = self
        menu.addItem(guideItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(
            title: "Quit WinMan",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    @objc private func openAccessibilitySettings() {
        AccessibilityManager.shared.openAccessibilityPreferences()
        AccessibilityManager.shared.checkAndPrompt()
    }
    
    @objc private func openScreenRecordingSettings() {
        // The menu item only appears when permission is NOT granted.
        // At this point the TCC dialog has already been shown (and dismissed/denied),
        // so calling CGRequestScreenCaptureAccess() again would be silently ignored.
        // Instead, show an NSAlert with instructions and open System Settings directly.
        ScreenRecordingManager.shared.showManualPermissionAlert()
    }
    
    @objc private func toggleEasyMoveResize() {
        PreferencesManager.shared.easyMoveResizeEnabled.toggle()
    }
    
    @objc private func toggleHotkeys() {
        PreferencesManager.shared.hotkeySnapEnabled.toggle()
    }
    
    @objc private func toggleAltTab() {
        PreferencesManager.shared.altTabEnabled.toggle()
    }
    
    @objc private func promptDefaultBrowser() {
        // Deferred: a modal alert must not run while AppKit is still tearing
        // down the menu that dispatched this action.
        DispatchQueue.main.async {
            BrowserRouterManager.shared.promptDefaultBrowserWarning(force: true)
        }
    }
    
    @objc private func toggleBrowserRouter() {
        let newValue = !PreferencesManager.shared.browserRouterEnabled
        PreferencesManager.shared.browserRouterEnabled = newValue
        rebuildMenuDeferred()
        if newValue {
            // Deferred: a modal alert must not run while AppKit is still
            // tearing down the menu that dispatched this action.
            DispatchQueue.main.async {
                BrowserRouterManager.shared.promptDefaultBrowserWarningIfNeeded()
            }
        }
    }
    
    @objc private func openURLFromClipboard() {
        BrowserRouterManager.shared.openFromClipboard()
    }
    
    public func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            BrowserRouterManager.shared.handle(url: url)
        }
    }
    
    public func application(_ application: NSApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([NSUserActivityRestoring]) -> Void) -> Bool {
        if userActivity.activityType == NSUserActivityTypeBrowsingWeb, let url = userActivity.webpageURL {
            BrowserRouterManager.shared.handle(url: url)
            return true
        }
        return false
    }
    
    @objc private func performMenuAction(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? WindowAction else { return }
        HotkeySnapEngine.shared.execute(action: action)
    }
    
    @objc private func openPreferences() {
        PreferencesWindowController.shared.show()
    }
    
    @objc private func openBrowserRouterPreferences() {
        PreferencesWindowController.shared.show(tab: .browserRouter)
    }
    
    @objc private func selectPrimaryBrowser(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        let prefs = PreferencesManager.shared
        if id == "prompt" {
            prefs.browserRouterBehavior = BrowserPickerBehavior.alwaysPrompt.rawValue
        } else {
            prefs.browserRouterDefaultBrowserBundleId = id
            prefs.browserRouterBehavior = BrowserPickerBehavior.openDefault.rawValue
        }
        rebuildMenuDeferred()
    }
    
    @objc private func setPresetCmdCtrl() {
        PreferencesManager.shared.setPreset(cmd: true, ctrl: true, opt: false, shift: false)
        rebuildMenuDeferred()
    }
    
    @objc private func setPresetOptCmd() {
        PreferencesManager.shared.setPreset(cmd: true, ctrl: false, opt: true, shift: false)
        rebuildMenuDeferred()
    }
    
    @objc private func setPresetCtrlOpt() {
        PreferencesManager.shared.setPreset(cmd: false, ctrl: true, opt: true, shift: false)
        rebuildMenuDeferred()
    }
    
    @objc private func setIconMonochrome() {
        PreferencesManager.shared.menuBarIconStyle = .monochrome
    }
    
    @objc private func setIconColor() {
        PreferencesManager.shared.menuBarIconStyle = .color
    }
    
    @objc private func showShortcutsGuide() {
        // Deferred: a modal alert must not run while AppKit is still tearing
        // down the menu that dispatched this action.
        DispatchQueue.main.async { [weak self] in
            self?.presentShortcutsGuide()
        }
    }
    
    private func presentShortcutsGuide() {
        let prefs = PreferencesManager.shared
        let modStr = prefs.displayString
        let alert = NSAlert()
        alert.messageText = "WinMan Quick Reference"
        alert.informativeText = """
        ALT-TAB WINDOW SWITCHER:
        • ⌥⇥ (Hold Option, press Tab): Open switcher overlay & cycle windows
        • ⇧⌥⇥ : Cycle backwards | Arrow keys: Navigate grid
        • Release Option : Focus and bring selected window to front
        • 1-9 : Direct jump to window by index
        • Type letters : Live search & filter open windows
        • W : Close window | M : Minimize | F : Fullscreen | Q : Quit app | Esc : Cancel
        
        MOUSE GESTURES (Easy-Move-Resize):
        • \(modStr) + Left-Click & Drag: Move window under mouse
        • \(modStr) + Right-Click & Drag: Resize window from nearest edge/corner
        • \(modStr) + ⇧ + Left-Click & Drag: Resize window (trackpad-friendly)
        
        KEYBOARD SHORTCUTS (Rectangle Snapping):
        • ⌃⌥↵ or ⌥⌘F : Maximize window
        • ⌃⌥⌫ or ⌥⌘R : Restore previous window size
        • ⌃⌥← / ⌃⌥→ : Left / Right half
        • ⌃⌥↑ / ⌃⌥↓ : Top / Bottom half
        • ⌃⌥U / ⌃⌥I : Top-Left / Top-Right quarter
        • ⌃⌥J / ⌃⌥K : Bottom-Left / Bottom-Right quarter
        • ⌃⌥D / ⌃⌥E / ⌃⌥F : Left / Center / Right third
        • ⌃⌥G / ⌃⌥T : Left / Right two-thirds
        • ⌃⌥C : Center window
        • ⌃⌥+ / ⌃⌥- : Make larger / smaller
        • ⌃⌥⌘→ / ⌃⌥⌘← : Move to next / previous display
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    public func applicationWillTerminate(_ notification: Notification) {
        stopEngines()
    }
}
