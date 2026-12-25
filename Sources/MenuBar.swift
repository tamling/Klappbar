import AppKit
import ApplicationServices

/// Holds the macOS visibility list. When the process ends, macOS shows everything again by itself.
final class Restriction {
    private var handle: Any?
    private var generation = 0

    static var isAvailable: Bool { HBNativeVisibilityIsAvailable() }

    func hold(_ allowed: [String], systemItems: [Int], completion: @escaping (Error?) -> Void) {
        generation += 1
        let current = generation
        HBNativeVisibilityActivate(systemItems.map { NSNumber(value: $0) }, allowed) { [weak self] newHandle, error in
            guard let self = self, current == self.generation else {
                if let stale = newHandle { HBNativeVisibilityInvalidate(stale) }
                return
            }
            guard let newHandle = newHandle else {
                self.release()
                completion(error ?? NSError(domain: "Klappbar", code: 1))
                return
            }
            let old = self.handle
            self.handle = newHandle
            if let old = old { HBNativeVisibilityInvalidate(old) }
            completion(nil)
        }
    }

    func release() {
        generation += 1
        if let handle = handle { HBNativeVisibilityInvalidate(handle) }
        handle = nil
    }
}

/// Uses Accessibility to read which apps have icons and where they are. Only `press` acts on them.
enum MenuBarReader {
    static var isTrusted: Bool { AXIsProcessTrusted() }

    static func requestTrust() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func read(completion: @escaping ([(bundle: String, midX: Double)]) -> Void) {
        let own = ProcessInfo.processInfo.processIdentifier
        let apps: [(pid: pid_t, bundle: String)] = NSWorkspace.shared.runningApplications.compactMap { app in
            guard let bundle = app.bundleIdentifier, app.processIdentifier != own,
                  !["xpc", "appex"].contains(app.bundleURL?.pathExtension ?? "") else { return nil }
            return (pid: app.processIdentifier, bundle: bundle)
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var found: [(bundle: String, midX: Double)] = []
            let lock = NSLock()
            DispatchQueue.concurrentPerform(iterations: apps.count) { index in
                let app = apps[index]
                let items: [(bundle: String, midX: Double)] = app.bundle == Logic.menuBarAgent
                    ? systemItems(of: app.pid, timeout: 0.4).compactMap { item in
                        frame(of: item.element).map { (bundle: item.id, midX: Double($0.midX)) }
                    }
                    : extras(of: app.pid, timeout: 0.4).compactMap { item in
                        frame(of: item).map { (bundle: app.bundle, midX: Double($0.midX)) }
                    }
                lock.lock()
                found += items
                lock.unlock()
            }
            DispatchQueue.main.async { completion(found) }
        }
    }

    enum PressResult { case pressed, noItem, refused }

    /// Presses the icon of an app or a macOS item so that its own menu opens.
    static func press(bundle: String, completion: @escaping (PressResult) -> Void) {
        let isSystemItem = SystemItem.with(id: bundle) != nil
        let owner = isSystemItem ? Logic.menuBarAgent : bundle
        let pids = NSRunningApplication.runningApplications(withBundleIdentifier: owner).map { $0.processIdentifier }
        let primaryTop = NSScreen.screens.first?.frame.maxY ?? 0
        // A hidden icon reports outdated coordinates outside the bar.
        let bars = NSScreen.screens.map { screen in
            CGRect(x: screen.frame.minX, y: primaryTop - screen.frame.maxY, width: screen.frame.width,
                   height: max(screen.frame.maxY - screen.visibleFrame.maxY, NSStatusBar.system.thickness))
        }
        DispatchQueue.global(qos: .userInteractive).async {
            var result = PressResult.noItem
            search: for pid in pids {
                let items = isSystemItem
                    ? systemItems(of: pid, timeout: 0.5).filter { $0.id == bundle }.map { $0.element }
                    : extras(of: pid, timeout: 0.5)
                for item in items {
                    guard let frame = frame(of: item),
                          bars.contains(where: { $0.contains(CGPoint(x: frame.midX, y: frame.midY)) }) else { continue }
                    result = .refused
                    for target in [item] + children(of: item) {
                        let error = AXUIElementPerformAction(target, "AXPress" as CFString)
                        // An open menu blocks the app's response: that counts as success.
                        if error == .success || error == .cannotComplete {
                            result = .pressed
                            break search
                        }
                    }
                }
            }
            DispatchQueue.main.async { completion(result) }
        }
    }

    /// Menus and popovers are at window level 101 or higher.
    static func hasOpenMenu(bundle: String) -> Bool {
        // Control Center shows the menus of macOS's own items.
        let owners = SystemItem.with(id: bundle) == nil ? [bundle] : ["com.apple.controlcenter", Logic.menuBarAgent]
        let pids = Set(owners.flatMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0) }
            .map { $0.processIdentifier })
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
                  let layer = window[kCGWindowLayer as String] as? Int else { return false }
            return layer >= 101
        }
    }

    /// Frames of the clock on all screens (coordinates from the top left).
    static func clockFrames() -> [CGRect] {
        guard let agent = NSRunningApplication.runningApplications(withBundleIdentifier: Logic.menuBarAgent).first
        else { return [] }
        return systemItems(of: agent.processIdentifier, timeout: 0.5)
            .filter { $0.id == "com.apple.menuextra.clock" }.compactMap { frame(of: $0.element) }
    }

    /// macOS's own items, which sit one level deeper than those of other apps.
    private static func systemItems(of pid: pid_t, timeout: Float) -> [(id: String, element: AXUIElement)] {
        extras(of: pid, timeout: timeout).flatMap { [$0] + children(of: $0) }.compactMap { element in
            guard let id = value(of: element, "AXIdentifier") as? String, SystemItem.with(id: id) != nil else { return nil }
            return (id: id, element: element)
        }
    }

    private static func extras(of pid: pid_t, timeout: Float) -> [AXUIElement] {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, timeout)
        guard let bar = value(of: app, "AXExtrasMenuBar") else { return [] }
        return children(of: bar as! AXUIElement)
    }

    private static func value(of element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success ? value : nil
    }

    private static func children(of element: AXUIElement) -> [AXUIElement] {
        value(of: element, "AXChildren") as? [AXUIElement] ?? []
    }

    private static func frame(of element: AXUIElement) -> CGRect? {
        guard let position = value(of: element, "AXPosition"), let size = value(of: element, "AXSize") else { return nil }
        var origin = CGPoint.zero
        var extent = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &extent), extent.width > 0 else { return nil }
        return CGRect(origin: origin, size: extent)
    }
}

/// macOS 27 sometimes leaves one desktop without any app icons, for example after an external display
/// was unplugged. Its menu bar process then has to start over; Klappbar cannot detect this reliably.
enum MenuBarRepair {
    /// macOS starts the process again by itself within about a second. Hidden icons stay hidden.
    static func restart() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: Logic.menuBarAgent) {
            kill(app.processIdentifier, SIGTERM)
        }
    }
}

/// Watches mouse clicks in the menu bar (mouse only, no keyboard; needs no permission).
final class MenuBarMouse {
    var onCommandDragEnd: (() -> Void)?
    var onPlainClick: ((CGPoint) -> Void)?
    private var monitors: [Any] = []
    private var dragging = false

    init() {
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseUp]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            self?.handle(event, isGlobal: true)
        }) { monitors.append(global) }
        // Klappbar's own folder icon produces local instead of global events.
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            self?.handle(event, isGlobal: false)
            return event
        }) { monitors.append(local) }
    }

    deinit { monitors.forEach { NSEvent.removeMonitor($0) } }

    private func handle(_ event: NSEvent, isGlobal: Bool) {
        guard let location = event.cgEvent?.location else { return }
        if event.type == .leftMouseDown {
            dragging = event.modifierFlags.contains(.command) && Self.screen(ofMenuBarPoint: location) != nil
        } else if dragging {
            dragging = false
            // macOS only rearranges the bar after the mouse button is released.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.onCommandDragEnd?() }
        } else if isGlobal, Self.screen(ofMenuBarPoint: location) != nil,
                  event.modifierFlags.intersection([.command, .control]).isEmpty {
            onPlainClick?(location)
        }
    }

    /// Screen whose menu bar contains the point.
    static func screen(ofMenuBarPoint point: CGPoint) -> NSScreen? {
        guard let primaryTop = NSScreen.screens.first?.frame.maxY else { return nil }
        return NSScreen.screens.first { screen in
            let top = primaryTop - screen.frame.maxY
            let height = max(screen.frame.maxY - screen.visibleFrame.maxY, NSStatusBar.system.thickness)
            return point.x >= screen.frame.minX && point.x <= screen.frame.maxX
                && point.y >= top && point.y <= top + height
        }
    }

    static func click(at point: CGPoint) {
        let source = CGEventSource(stateID: .privateState)
        for type in [CGEventType.leftMouseDown, .leftMouseUp] {
            let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: .left)
            event?.flags = []
            event?.setIntegerValueField(.mouseEventClickState, value: 1)
            event?.post(tap: .cghidEventTap)
        }
    }
}
