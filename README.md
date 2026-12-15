# WinMan ⊞

[![CI](https://github.com/augustobott/winman/actions/workflows/ci.yml/badge.svg)](https://github.com/augustobott/winman/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/augustobott/winman?color=blue)](https://github.com/augustobott/winman/releases)

> ### 🐧 Coming from Linux?
> On Linux desktop environments (GNOME, KDE Plasma, XFCE, Sway/i3), ergonomic window management is second nature:
> - **Move & Resize from Anywhere**: Hold `Alt` (or `Super`) and drag anywhere inside a window—no pixel-hunting for title bars.
> - **True Per-Window Alt-Tab**: Cycle through individual application windows, not just top-level app icons.
> - **Keyboard Snapping & Tiling**: Effortless halves, thirds, and quarters via native hotkeys or lightweight desktop extensions.
>
> On macOS, none of this exists out of the box. Restoring that muscle memory typically means finding, installing, and configuring multiple separate utilities and helper extensions.
>
> **WinMan** solves this by unifying all three essential capabilities into a single, native, high-performance macOS app.

A native macOS super app combining **Easy-Move-Resize**, **Rectangle window snapping**, **AltTab (Community & Pro Unlocked)**, and a **Smart Browser Router** into a single unified utility.

<p align="center">
  <img src="Sources/WinMan/Resources/AppIcon.png" width="160" alt="WinMan App Icon" />
</p>

## Download

Download the latest version of `WinMan.zip` from the **[GitHub Releases page](https://github.com/augustobott/winman/releases)**.

Unzip `WinMan.zip` and drag `WinMan.app` to your `/Applications` folder!

> [!IMPORTANT]
> Because WinMan is built and distributed without a paid Apple Developer account, macOS Gatekeeper will attach a "Quarantine" flag when you download it via a web browser. When you try to open it, macOS may incorrectly state the app is "damaged and can't be opened."
> 
> To remove this flag and run the app, open your Terminal and run:
> ```bash
> xattr -r -d com.apple.quarantine /Applications/WinMan.app
> ```

## Features

### 1. Alt-Tab Window Switcher (All Pro Features Unlocked)
Brings the beloved Windows-style window switcher to macOS with zero paywalls or limitations:
- **Most Recently Used (MRU) Ordering**: Current window is listed first (#0), followed by the last focused window (#1), 2nd to last (#2), etc. Quick-tap `⌥⇥` toggles seamlessly between your two most recent windows!
- **Trigger**: Hold `⌥ Option` and press `⇥ Tab` (`⌥⇥`) to display the live visual switcher HUD.
- **Navigation**:
  - Press `Tab` repeatedly to cycle forward.
  - Press `Shift + Tab` (`⇧⌥⇥`) to cycle backward.
  - Arrow keys (`←`, `→`, `↑`, `↓`) to navigate tiles.
- **Commit & Switch**: Release the `Option` key to instantly focus and bring the selected window to the front. Or hit `Return`. Press `Esc` to cancel.
- **Live Thumbnails**: High-resolution window previews captured in real time with application icons and title badges.
- **🔎 Live Search in Switcher**: Type letters while the switcher is visible to instantly filter open windows by application name or window title.
- **🔢 Direct 1–9 Jump Shortcuts**: Press keys `1` through `9` to jump directly to any indexed window.
- **⚡️ In-Switcher Window Actions**:
  - `W`: Close the selected window
  - `M`: Minimize the selected window
  - `H`: Hide the target application
  - `F`: Toggle Fullscreen / Maximize
  - `Q`: Quit the target application

---

### 2. Easy-Move-Resize (Drag from Anywhere)
No need to carefully aim for the window's title bar:
- **Move**: Hold your selected modifier keys (Default: `⌥ + ⌘`, configurable to `⌃ + ⌥`, `⌘ + ⌃`, or custom) and **Left-Click & Drag** anywhere inside any window.
- **Resize**: Hold modifier keys and **Right-Click & Drag** anywhere inside any window to dynamically resize it from the nearest edge/corner.
- **Trackpad-friendly Resize**: Hold modifier keys + `⇧` (Shift) and **Left-Click & Drag** to resize.
- **Custom Modifiers**: Change modifiers on the fly from the Menu Bar submenu or open the **Preferences...** (`⌘,`) window!

---

### 3. Rectangle Hotkey Snapping & Management
Quickly snap and reposition windows with global keyboard shortcuts:

| Action | Shortcut (Ctrl+Opt) | Alternative (Cmd+Opt) |
| :--- | :--- | :--- |
| **Maximize** | `⌃⌥↵` (Ctrl + Opt + Enter) | `⌥⌘F` (Opt + Cmd + F) |
| **Restore Previous Size** | `⌃⌥⌫` (Ctrl + Opt + Backspace) | `⌥⌘R` (Opt + Cmd + R) |
| **Left Half** | `⌃⌥←` (Ctrl + Opt + Left Arrow) | |
| **Right Half** | `⌃⌥→` (Ctrl + Opt + Right Arrow) | |
| **Top Half** | `⌃⌥↑` (Ctrl + Opt + Up Arrow) | |
| **Bottom Half** | `⌃⌥↓` (Ctrl + Opt + Down Arrow) | |
| **Top Left Quarter** | `⌃⌥U` | |
| **Top Right Quarter** | `⌃⌥I` | |
| **Bottom Left Quarter** | `⌃⌥J` | |
| **Bottom Right Quarter** | `⌃⌥K` | |
| **Left Third** | `⌃⌥D` | |
| **Center Third** | `⌃⌥E` | |
| **Right Third** | `⌃⌥F` | |
| **Left Two Thirds** | `⌃⌥G` | |
| **Right Two Thirds** | `⌃⌥T` | |
| **Center Window** | `⌃⌥C` | |
| **Make Larger** | `⌃⌥+` | |
| **Make Smaller** | `⌃⌥-` | |
| **Next Display** | `⌃⌥⌘→` | |
| **Previous Display** | `⌃⌥⌘←` | |

---

### 4. Smart Browser Router
Route web links to specific browsers automatically based on domain patterns, or choose on the fly with a keyboard-driven HUD:
- **System Default Browser**: Registered as a recognized macOS web browser in **System Settings > Desktop & Dock > Default web browser**.
- **Domain & Path Routing Rules**: Route specific URLs to chosen browsers (e.g., work apps to Chrome, personal links to Safari, meetings to a dedicated client).
- **Interactive Browser Picker HUD**: Clean visual overlay showing installed browsers with app icons. Cycle with arrow keys or hit `1`–`9` for instant selection.
- **⌥ Option-Click Override**: Hold `⌥ Option` when clicking any link to force the Browser Picker overlay to appear.
- **Privacy Parameter Stripping**: Automatically removes tracking tokens (`utm_*`, `fbclid`, `gclid`, etc.) before opening URLs.
- **Menu Bar Quick-Switching**: Switch your active default browser directly from the menu bar item, complete with app icons and checkmarks.
- **Open URL from Clipboard**: Route URLs stored in your clipboard with a single click.

---

### 5. Preferences & Menu Bar Integration
- **Menu Bar Icon**: Custom window-grid icon matching the app branding.
  - **Monochrome**: Clean grayscale template icon that dynamically adapts to macOS Light and Dark modes.
  - **Vibrant Color**: Full-color miniature icon.
  - Switch styles directly from the **Menu Bar Icon** submenu or within **Preferences (`⌘,`)**.
- **Preferences (`⌘,`)**:
  - **Global**: Configure "Start at Login" and global app preferences.
  - **Move & Resize**: Configure Easy-Move-Resize modifier keys and mouse button bindings.
  - **Snapping**: Configure snap modifiers and hotkeys.
  - **Alt-Tab**: Configure window switcher (thumbnails, live search, 1-9 direct jump, scope).
  - **Browser Router**: Set primary browser, default action, URL routing rules, tracking cleaner, and verify default browser status.
- Fast modifier preset switcher (`⌘ + ⌃`, `⌥ + ⌘`, `⌃ + ⌥`).
- Toggle individual engines (Alt-Tab vs. Easy Move & Resize vs. Hotkeys vs. Browser Router).
- Execute any layout directly from the **Window Actions** menu.
- Quick access to the Shortcuts & Gestures reference cheat sheet.

---

## Getting Started

### Building

```bash
# Build the WinMan.app bundle:
make app

# Or run directly from terminal:
swift run
```

### Installation (Optional)

To install to your `/Applications` directory:
```bash
make install
```

### Accessibility Permissions

Window managers on macOS require Accessibility permissions to resize windows, switch windows, and listen to global mouse/keyboard shortcuts:

1. When you first launch `WinMan`, macOS will prompt you to grant Accessibility access.
2. If prompted, click **Open System Settings** (or navigate to **System Settings -> Privacy & Security -> Accessibility**).
3. Toggle the switch next to **WinMan** (or your terminal application if running via `swift run`) to **ON**.

---

## Changelog

### v2.1.4
- **Fixed Ghost Menu Window**: Selecting some items from the menu bar icon could leave an orphaned floating window showing menu text, in front of all other content, until the status icon was clicked again. Menu rebuilds and modal dialogs triggered from menu actions (browser selection, modifier presets, icon style, router toggles, warning prompts, shortcuts guide) are now deferred to the next run-loop turn, so the menu is never mutated while the system is tearing it down.

### v2.1.3
- **Simplified Icon Style Names**: The menu bar icon options are now simply **Monochrome** and **Vibrant Color**; your chosen style is preserved on upgrade.
- **Faster Drag Initiation**: Easy-Move-Resize now swallows the drag-initiating click immediately and resolves the window under the cursor asynchronously, keeping heavy Accessibility lookups out of the system event-tap callback (no more tap-timeout hitches on apps with complex window trees).
- **Leaner Menu & Activation Updates**: The status menu now refreshes and rebuilds exactly once per open (previously twice), and Browser Router only invalidates SwiftUI views when the browser list or default-browser status actually changes.

### v2.1.2
- **Easy-Move-Resize Honors Your Configured Modifier**:
  - Drag-to-move and right-click-drag resize now trigger only on the modifier combination you configure in Preferences. Previously `⌘⌥` and `⌃⌥` were hard-coded as always-on fallbacks, silently overriding a custom configuration.
- **Browser Router Strips All `utm_*` Parameters**:
  - Tracking-parameter cleaning now removes any `utm_*` query parameter (e.g. `utm_foo`), matching the advertised behavior, alongside the previously hard-coded list (`utm_source`, `fbclid`, `gclid`, etc.).

### v2.1.1
- **Consistent Defaults Across Install, Reset, and UI**:
  - "Reset Defaults" for Move & Resize now restores the documented default modifier (`⌥ + ⌘`); it previously reset to `⌘ + ⌃`, which did not match a fresh install.
  - The Preferences preset picker now marks the correct combination (`⌥ + ⌘`) as the default.
  - Alt-Tab live thumbnails, live search, and 1–9 quick-jump now default to **off** on a fresh install (previously on), and "Reset Defaults" now matches. A new install no longer prompts for Screen Recording permission until thumbnails are enabled.
  - A one-time migration preserves the previous "on" state when upgrading from v2.1.0 or earlier with existing preferences; a deliberate "off" is always respected.

### v2.1.0
- **Safer Global Reset & Hermetic Tests**:
  - "Reset Global Defaults" now resets in-app settings only; it no longer silently disables "Start at login." Auto-launch is controlled exclusively through its toggle.
  - Unit tests no longer mutate real system state — removed calls that could hijack the default web browser (LaunchServices) or unregister the login item (SMAppService) when running `swift test`.

### v2.0.4
- **Alt-Tab Window Switcher & Workspace Stability**:
  - Ensured reliable window activation on macOS 14+ across spaces by pairing `NSApp.yieldActivation(to:)` with `.activateIgnoringOtherApps` and unminimizing minimized windows when selected.
  - Eliminated the empty "0 Open Windows" popup when switching spaces by observing `activeSpaceDidChangeNotification` to dismiss the overlay and guarding against empty window collections.
  - Discarded 0-size and transparent captures in thumbnail generation so tiles gracefully fall back to native app icons.
- **Refined Browser Detection & Filtering**:
  - Filtered out non-browser tools, terminal emulators (e.g., iTerm2, cmux, Kitty, Alacritty, Warp), media converters/downloaders (e.g., "YouTube to MP3", Downie), and other utilities that register `http`/`https` URL schemes.
  - Added a curated registry of known macOS browsers (Safari, Chrome, Firefox, Tor Browser, Opera, Arc, Brave, Edge, Zen, Orion, Vivaldi, DuckDuckGo, etc.) alongside intelligent heuristic validation.
  - Added Tor Browser (`org.torproject.torbrowser`) to high-priority browser sorting.
  - Automatically sanitizes existing default browser preferences if previously set to an excluded non-browser tool.

### v2.0.3
- **Default Browser Warning & Direct System Settings Integration**:
  - Automatically checks if WinMan is set as the macOS default web browser on launch and when Browser Router is toggled on.
  - Displays a warning dialog directing the user to *System Settings → Desktop & Dock → Default web browser* with a one-click button to open the settings pane directly.
  - Invokes LaunchServices default handler registration (`LSSetDefaultHandlerForURLScheme` and `LSSetDefaultRoleHandlerForContentType`) to prompt or set default browser automatically.
  - Added warning indicators (`⚠️ WinMan is Not Default Browser...`) in both the menu bar status section and the Browser Router submenu.
  - Added a Default Web Browser status row to the Global Settings tab in Preferences.
  - Added a "Check if WinMan is default browser on launch" toggle with suppression support ("Do not check on startup").

### v2.0.2
- **Transparent Menu Bar Icons**:
  - Eliminated the opaque white/gray background on menu bar icons in both Monochrome and Vibrant Color styles.
  - Redesigned the `Monochrome` icon with clean window frame outlines and transparent window panes, seamlessly blending into light and dark macOS menu bars.
  - Re-exported and programmatically backed `Vibrant Color` menu bar icons with 100% transparent alpha channels (`hasAlpha: true`), completely removing the white square border.

### v2.0.1
- **Menu Bar Quick Browser Switching**: Added a rich Browser Router submenu to the menu bar showing all detected browsers with their 16×16 app icons and checkmarks for instantaneous primary browser switching without opening Preferences.
- **System Default Browser Integration**: Registered `CFBundleURLTypes` (`http`/`https`), `CFBundleDocumentTypes` (`public.html`/`public.xhtml`), and `NSUserActivityTypes` (`NSUserActivityTypeBrowsingWeb`) in `Info.plist`, allowing WinMan to be recognized by macOS LaunchServices and selected as the default web browser in *System Settings > Desktop & Dock*.
- **Preferences & Status Improvements**:
  - Added a dedicated "Global" tab in Preferences featuring the "Start at login" toggle.
  - Added a Default Browser status banner in Preferences with a one-click button to open macOS System Settings.
  - Implemented tab deep-linking (`PreferencesWindowController.show(tab:)`) from the menu bar directly to specific preference panes.
- **LaunchServices Auto-Registration**: Updated `make install` to refresh LaunchServices automatically via `lsregister` upon installation.

### v2.0.0
- **Smart Browser Router**: Native link interceptor and router.
  - Domain and path pattern routing rules.
  - Browser Picker HUD with keyboard shortcuts and 1–9 quick numbers.
  - Privacy tracking query parameter cleaner (`utm_*`, `fbclid`, `gclid`, etc.).
  - Hold `⌥ Option` when clicking any link to trigger the picker on demand.
  - Open URL from clipboard.

---

## Credits

WinMan combines and is heavily inspired by the phenomenal work done by the open-source community. Special thanks to:

* **[Rectangle](https://github.com/rxhanson/Rectangle)**: For the inspiration behind the keyboard shortcut window snapping and management mechanics.
* **[AltTab](https://github.com/lwouis/alt-tab-macos)**: For the inspiration behind the visual window switcher HUD and window discovery techniques.
* **[Easy Move+Resize](https://github.com/dmarcotte/easy-move-resize)**: For the inspiration behind the global modifier-drag window manipulation.
