import Foundation
import AppKit
import CoreGraphics

@MainActor
public final class EasyMoveResizeEngine {
    public static let shared = EasyMoveResizeEngine()
    
    private var tapManager: EventTapManager?
    
    private enum DragIntent: Equatable {
        case move
        case resize
    }
    
    private enum DragMode: Equatable {
        case none
        /// A drag-initiating mouse-down was swallowed and the window under
        /// the cursor is being resolved asynchronously.
        case pending(DragIntent)
        case moving
        case resizing(isRightSide: Bool, isBottomSide: Bool)
    }
    
    private var currentMode: DragMode = .none
    /// Monotonically increasing token identifying the latest pending drag
    /// resolution; stale resolutions (superseded mouse-downs or mouse-ups)
    /// are discarded by comparing against it.
    private var pendingDragToken: Int = 0
    private var activeWindow: AXWindow?
    private var initialMouseLocation: CGPoint = .zero
    private var initialWindowFrame: CGRect = .zero
    private var lastDragUpdate: Date = .distantPast
    
    public var isEnabled: Bool = true
    
    private init() {}
    
    public func start() {
        guard tapManager == nil else { return }
        
        let eventMask: CGEventMask = (1 << CGEventType.leftMouseDown.rawValue) |
                                     (1 << CGEventType.leftMouseDragged.rawValue) |
                                     (1 << CGEventType.leftMouseUp.rawValue) |
                                     (1 << CGEventType.rightMouseDown.rawValue) |
                                     (1 << CGEventType.rightMouseDragged.rawValue) |
                                     (1 << CGEventType.rightMouseUp.rawValue)
        
        let manager = EventTapManager(label: "Easy-Move-Resize engine", eventMask: eventMask) { [weak self] proxy, type, event in
            guard let self = self else { return Unmanaged.passRetained(event) }
            return self.handleEvent(proxy: proxy, type: type, event: event)
        }
        manager.start()
        self.tapManager = manager
    }
    
    public func stop() {
        tapManager?.stop()
        self.tapManager = nil
        self.currentMode = .none
        self.activeWindow = nil
    }
    
    private func minDragInterval(at location: CGPoint) -> TimeInterval {
        // Find which screen contains the cursor to honor its native refresh rate (e.g. 60Hz vs 120Hz ProMotion)
        for screen in NSScreen.screens {
            let axFrame = AXWindow.screenAXFrame(screen)
            if axFrame.contains(location) {
                let fps = max(60, screen.maximumFramesPerSecond)
                // Use 85% of nominal frame duration to accommodate runloop/timer jitter
                return (1.0 / Double(fps)) * 0.85
            }
        }
        return (1.0 / 120.0) * 0.85
    }
    
    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        guard isEnabled else {
            return Unmanaged.passRetained(event)
        }
        
        // Unconditionally terminate active drag/resize session on mouse up,
        // even if the user released modifier keys before releasing the mouse button.
        if (type == .leftMouseUp || type == .rightMouseUp) && currentMode != .none {
            self.currentMode = .none
            self.activeWindow = nil
            return nil
        }
        
        let flags = event.flags
        let relevantModifiers: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate, .maskShift]
        let currentFlags = flags.intersection(relevantModifiers)
        
        let prefs = PreferencesManager.shared
        let targetMoveFlags = prefs.moveModifiersMask
        
        // Rely solely on the user's configured modifier mask; previously ⌘⌥ and ⌃⌥
        // were also hard-coded here, which silently overrode a custom configuration.
        // An empty mask (no modifiers selected) intentionally disables drag-to-move/
        // resize so ordinary clicks are never intercepted.
        let isMoveMatch = !targetMoveFlags.isEmpty && currentFlags == targetMoveFlags
        
        guard isMoveMatch else {
            if type == .leftMouseDown {
                // Normal click on a window - track focus after activation settles
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    WindowFocusTracker.shared.updateFrontmostFocus()
                }
            }
            return Unmanaged.passRetained(event)
        }
        
        let mouseLocation = event.location
        
        switch type {
        case .leftMouseDown:
            // Swallow the down event immediately and resolve the window under
            // the cursor asynchronously (see beginPendingDrag).
            beginPendingDrag(intent: .move, at: mouseLocation)
            return nil // Intercept & swallow event
            
        case .rightMouseDown:
            guard prefs.resizeWithRightClick else { break }
            beginPendingDrag(intent: .resize, at: mouseLocation)
            return nil // Intercept & swallow event
            
        case .leftMouseDragged:
            let now = Date()
            guard now.timeIntervalSince(lastDragUpdate) >= minDragInterval(at: mouseLocation) else { return nil }
            lastDragUpdate = now
            
            switch currentMode {
            case .pending:
                // Window resolution in flight; hold the gesture until it
                // completes (the event stays swallowed).
                return nil
            case .moving:
                if let window = activeWindow {
                    let dx = mouseLocation.x - initialMouseLocation.x
                    let dy = mouseLocation.y - initialMouseLocation.y
                    var newOrigin = CGPoint(x: initialWindowFrame.origin.x + dx, y: initialWindowFrame.origin.y + dy)
                    
                    let proposedFrame = CGRect(origin: newOrigin, size: initialWindowFrame.size)
                    
                    // Constrain Y so the window titlebar does not get dragged completely above the menu bar:
                    if let screen = window.targetScreen(forFrame: proposedFrame) {
                        let sf = AXWindow.screenAXVisibleFrame(screen)
                        newOrigin.y = max(sf.minY, min(newOrigin.y, sf.maxY - 20))
                    }
                    
                    // Constrain X across the union of ALL screens so the window can move smoothly
                    // between monitors without artificial edge traps or sudden jumps.
                    let allAXFrames = NSScreen.screens.map { AXWindow.screenAXFrame($0) }
                    if let minX = allAXFrames.map({ $0.minX }).min(),
                       let maxX = allAXFrames.map({ $0.maxX }).max() {
                        newOrigin.x = max(minX - initialWindowFrame.width + 40, min(newOrigin.x, maxX - 40))
                    }
                    
                    window.setPosition(newOrigin)
                    return nil
                }
            case .resizing(let isRightSide, let isBottomSide):
                if let window = activeWindow {
                    resizeWindow(window, mouseLocation: mouseLocation, isRight: isRightSide, isBottom: isBottomSide)
                    return nil
                }
            case .none:
                break
            }
            
        case .rightMouseDragged:
            if case .pending = currentMode {
                // Window resolution in flight; hold the gesture (swallowed).
                return nil
            }
            let now = Date()
            guard now.timeIntervalSince(lastDragUpdate) >= minDragInterval(at: mouseLocation) else { return nil }
            lastDragUpdate = now
            
            if case .resizing(let isRightSide, let isBottomSide) = currentMode, let window = activeWindow {
                resizeWindow(window, mouseLocation: mouseLocation, isRight: isRightSide, isBottom: isBottomSide)
                return nil
            }
            
        case .leftMouseUp, .rightMouseUp:
            if currentMode != .none {
                self.currentMode = .none
                self.activeWindow = nil
                return nil
            }
            
        default:
            break
        }
        
        return Unmanaged.passRetained(event)
    }
    
    /// Marks a drag-initiating mouse-down as pending and defers the AX window
    /// lookup to the next run-loop turn.
    ///
    /// The lookup (`AXWindow.windowAt` + `frame`) is heavy Accessibility IPC;
    /// running it synchronously inside the event-tap callback can exceed the
    /// tap's ~200 ms budget on apps with large or complex AX trees, which
    /// makes the system disable the tap. The down event is swallowed right
    /// away instead; drag events that arrive while resolution is in flight
    /// are held until it completes. Trade-off: a modifier-click that lands on
    /// no window is now absorbed rather than passed through.
    private func beginPendingDrag(intent: DragIntent, at point: CGPoint) {
        pendingDragToken += 1
        let token = pendingDragToken
        currentMode = .pending(intent)
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                self?.finishPendingDragIfNeeded(token: token, intent: intent, at: point)
            }
        }
    }
    
    private func finishPendingDragIfNeeded(token: Int, intent: DragIntent, at point: CGPoint) {
        // A newer mouse-down (token mismatch) or a mouse-up (mode reset) must
        // win over an earlier, still-pending resolution.
        guard pendingDragToken == token, currentMode == .pending(intent) else { return }
        
        guard let window = AXWindow.windowAt(point: point), let frame = window.frame else {
            currentMode = .none
            activeWindow = nil
            return
        }
        
        activeWindow = window
        initialMouseLocation = point
        initialWindowFrame = frame
        window.saveCurrentForRestore()
        
        switch intent {
        case .move:
            currentMode = .moving
        case .resize:
            let isRight = point.x >= frame.midX
            let isBottom = point.y >= frame.midY
            currentMode = .resizing(isRightSide: isRight, isBottomSide: isBottom)
        }
    }
    
    private func resizeWindow(_ window: AXWindow, mouseLocation: CGPoint, isRight: Bool, isBottom: Bool) {
        let dx = mouseLocation.x - initialMouseLocation.x
        let dy = mouseLocation.y - initialMouseLocation.y
        
        var newX = initialWindowFrame.origin.x
        var newY = initialWindowFrame.origin.y
        var newWidth = initialWindowFrame.width
        var newHeight = initialWindowFrame.height
        
        let minSize: CGFloat = 120
        
        if isRight {
            newWidth = max(minSize, initialWindowFrame.width + dx)
        } else {
            let proposedWidth = initialWindowFrame.width - dx
            if proposedWidth >= minSize {
                newWidth = proposedWidth
                newX = initialWindowFrame.origin.x + dx
            } else {
                newWidth = minSize
                newX = initialWindowFrame.maxX - minSize
            }
        }
        
        if isBottom {
            newHeight = max(minSize, initialWindowFrame.height + dy)
        } else {
            let proposedHeight = initialWindowFrame.height - dy
            if proposedHeight >= minSize {
                newHeight = proposedHeight
                newY = initialWindowFrame.origin.y + dy
            } else {
                newHeight = minSize
                newY = initialWindowFrame.maxY - minSize
            }
        }
        
        let newRect = CGRect(x: newX, y: newY, width: newWidth, height: newHeight)
        window.setFrame(newRect, saveCurrentForRestore: false)
    }
}
