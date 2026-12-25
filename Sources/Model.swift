import AppKit
import Combine
import ServiceManagement

struct AppRow: Identifiable {
    let id: String
    let name: String
    let icon: NSImage
    let running: Bool
    let note: String?
}

/// One line of the traffic light in the app selection.
struct Check: Identifiable {
    enum State { case good, limited, bad }
    let id: String
    let state: State
    let text: String
    let help: String
}

final class Model: ObservableObject {
    @Published private(set) var hiddenRows: [AppRow] = []
    @Published private(set) var visibleRows: [AppRow] = []
    @Published private(set) var folded = false
    @Published var display: FolderDisplay { didSet { defaults.set(display.rawValue, forKey: "display") } }
    @Published var content: FolderContent { didSet { defaults.set(content.rawValue, forKey: "content") } }
    @Published var folderColor: FolderColor {
        didSet { defaults.set(folderColor == .standard ? nil : folderColor.hex, forKey: "folderColor") }
    }
    @Published private(set) var trusted = MenuBarReader.isTrusted
    @Published private(set) var message: String?
    @Published private(set) var startsAtLogin = SMAppService.mainApp.status == .enabled

    /// Center of the folder icon and screen width; provided by the AppDelegate.
    var arrow: () -> (x: Double, screen: ClosedRange<Double>)? = { nil }

    /// Opens macOS's color picker; provided by the AppDelegate.
    var chooseFolderColor: () -> Void = {}

    /// Called once the user has granted the permission.
    var onTrusted: () -> Void = {}

    private let own = Bundle.main.bundleIdentifier ?? "no.timoamling.klappbar"
    private let defaults = UserDefaults.standard
    private let restriction = Restriction()
    private let mouse = MenuBarMouse()
    private var hidden: Set<String>
    /// Apps for which an icon has been read before (only with Accessibility).
    private var known: Set<String>
    private var sides: [String: Side] = [:]
    private var lastAllowed: [String] = []
    /// App whose icon is briefly shown so that its menu can open.
    private var revealed: String?
    private var revealToken = 0
    private var runningObserver: NSKeyValueObservation?
    private var trustTimer: Timer?
    private var openedClock = false
    private var ignoreClicksUntil = Date.distantPast

    init() {
        hidden = Set(defaults.stringArray(forKey: "hidden") ?? [])
        known = Set(defaults.stringArray(forKey: "known") ?? [])
        display = FolderDisplay(rawValue: defaults.string(forKey: "display") ?? "") ?? .folder
        content = FolderContent(rawValue: defaults.string(forKey: "content") ?? "") ?? .fan
        folderColor = FolderColor(hex: defaults.string(forKey: "folderColor") ?? "") ?? .standard
        mouse.onCommandDragEnd = { [weak self] in self?.commandDragEnded() }
        mouse.onPlainClick = { [weak self] point in self?.menuBarClicked(at: point) }
        runningObserver = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in
            DispatchQueue.main.async { self?.runningAppsChanged() }
        }
        rebuildRows()
    }

    var hasHiddenApps: Bool { !hidden.isEmpty }

    func resetFolderColor() {
        folderColor = .standard
        if NSColorPanel.sharedColorPanelExists { NSColorPanel.shared.color = folderColor.nsColor }
    }

    // MARK: Collapsing and expanding

    func setFolded(_ fold: Bool, completion: @escaping () -> Void = {}) {
        guard fold, !hidden.isEmpty else {
            revealed = nil
            restriction.release()
            folded = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.readIcons() }
            return
        }
        guard Restriction.isAvailable else {
            message = "This version of macOS does not support hiding menu bar icons. Klappbar needs macOS 27."
            return
        }
        guard Bundle.main.bundlePath.hasPrefix("/Applications/") else {
            message = "Klappbar must be in /Applications, otherwise macOS hides the folder too."
            return
        }
        lastAllowed = currentAllowList()
        let visible = Logic.allowedSystemItems(hidden: hidden.subtracting([revealed].compactMap { $0 }))
        restriction.hold(lastAllowed, systemItems: visible) { [weak self] error in
            guard let self = self else { return }
            self.folded = error == nil
            self.message = error.map { "macOS refused to hide the icons: \($0.localizedDescription)" }
            completion()
        }
    }

    func toggle() { setFolded(!folded) }

    func setVisible(_ visible: Bool, _ bundle: String) {
        if visible { hidden.remove(bundle) } else { hidden.insert(bundle) }
        saveHidden()
        // Apply right away, so that the switch has a visible effect immediately.
        if folded || !visible { setFolded(true) }
    }

    func quit() {
        restriction.release()
        NSApp.terminate(nil)
    }

    func setStartsAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            message = "Login item: \(error.localizedDescription)"
        }
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }

    // MARK: Traffic light

    var checks: [Check] {
        let installed = Bundle.main.bundlePath.hasPrefix("/Applications/")
        let available = Restriction.isAvailable
        return [
            Check(id: "accessibility", state: trusted ? .good : .limited,
                  text: trusted ? "Accessibility: allowed" : "Accessibility: not allowed",
                  help: trusted ? "Klappbar can see which apps have an icon and open their menus."
                      : "Without it, the list is only a guess, and app menus and ⌘-dragging do not work."),
            Check(id: "folder", state: installed ? .good : .bad,
                  text: installed ? "In the Applications folder" : "Not in the Applications folder",
                  help: "Klappbar only works from /Applications."),
            Check(id: "macos", state: available ? .good : .bad,
                  text: available ? "macOS supports hiding" : "macOS does not support hiding",
                  help: "Klappbar needs macOS 27."),
        ]
    }

    // MARK: Opening an app from the folder

    /// If the app is running and the permission is granted, its own menu opens. Otherwise the app is opened.
    func open(_ bundle: String) {
        let isSystemItem = SystemItem.with(id: bundle) != nil
        guard MenuBarReader.isTrusted else { return isSystemItem ? requestTrust() : launch(bundle) }
        guard isSystemItem || runningBundles().contains(bundle) else { return launch(bundle) }
        revealToken += 1
        let token = revealToken
        guard folded else { return pressIcon(bundle, token: token, attempts: 1) }
        revealed = bundle
        setFolded(true) { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self?.pressIcon(bundle, token: token, attempts: 12) }
        }
    }

    private func launch(_ bundle: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
    }

    private func pressIcon(_ bundle: String, token: Int, attempts: Int) {
        guard token == revealToken else { return }
        MenuBarReader.press(bundle: bundle) { [weak self] result in
            guard let self = self, token == self.revealToken else { return }
            switch result {
            case .pressed:
                self.watchMenu(of: bundle, token: token, started: Date(), menuSeen: false)
            case .noItem where attempts > 1:
                // macOS first has to rebuild the bar after the restriction is lifted.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.pressIcon(bundle, token: token, attempts: attempts - 1)
                }
            case .noItem, .refused:
                self.launch(bundle)
                self.conceal()
            }
        }
    }

    /// Waits until the menu (or the app's window) is closed, then hides the icon again.
    private func watchMenu(of bundle: String, token: Int, started: Date, menuSeen: Bool) {
        guard token == revealToken, revealed == bundle else { return }
        let isOpen = MenuBarReader.hasOpenMenu(bundle: bundle)
        let age = Date().timeIntervalSince(started)
        let isActive = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).contains { $0.isActive }
        guard Logic.keepsRevealed(menuOpen: isOpen, menuSeen: menuSeen, appActive: isActive, age: age) else {
            return conceal()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.watchMenu(of: bundle, token: token, started: started, menuSeen: menuSeen || isOpen)
        }
    }

    private func conceal() {
        guard revealed != nil else { return }
        revealed = nil
        if folded { setFolded(true) }
    }

    // MARK: List

    func refresh() {
        trusted = MenuBarReader.isTrusted
        startsAtLogin = SMAppService.mainApp.status == .enabled
        rebuildRows()
        readIcons()
    }

    /// Asks once per version: after an update macOS may no longer accept the earlier permission.
    /// Returns whether macOS is showing its dialog now.
    func requestTrustOnce() -> Bool {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        guard !MenuBarReader.isTrusted, defaults.string(forKey: "askedForTrust") != version else { return false }
        defaults.set(version, forKey: "askedForTrust")
        requestTrust()
        return true
    }

    func requestTrust() {
        MenuBarReader.requestTrust()
        trustTimer?.invalidate()
        trustTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard MenuBarReader.isTrusted else { return }
            timer.invalidate()
            self?.refresh()
            self?.onTrusted()
        }
    }

    private func readIcons() {
        guard MenuBarReader.isTrusted else { return }
        MenuBarReader.read { [weak self] items in
            guard let self = self else { return }
            self.remember(items)
            self.sides.merge(self.currentSides(items)) { _, new in new }
        }
    }

    private func remember(_ items: [(bundle: String, midX: Double)]) {
        let found = Set(items.map { $0.bundle }).filter { Logic.isManageable($0, own: own) }
        if !found.isSubset(of: known) {
            known.formUnion(found)
            defaults.set(known.sorted(), forKey: "known")
        }
        rebuildRows()
    }

    private func currentSides(_ items: [(bundle: String, midX: Double)]) -> [String: Side] {
        guard let arrow = arrow() else { return [:] }
        return Logic.sides(items: items.filter { Logic.isManageable($0.bundle, own: own) },
                           arrowX: arrow.x, screen: arrow.screen)
    }

    private func currentAllowList() -> [String] {
        Logic.allowList(running: runningBundles(), hidden: hidden.subtracting([revealed].compactMap { $0 }), own: own)
    }

    private func runningBundles() -> Set<String> {
        Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier })
    }

    private func runningAppsChanged() {
        rebuildRows()
        // New apps stay visible: for that, the held list has to include them.
        guard folded, currentAllowList() != lastAllowed else { return }
        setFolded(true)
    }

    private func saveHidden() {
        defaults.set(hidden.sorted(), forKey: "hidden")
        rebuildRows()
    }

    private func rebuildRows() {
        var rows: [String: AppRow] = [:]
        for app in NSWorkspace.shared.runningApplications {
            guard let bundle = app.bundleIdentifier, rows[bundle] == nil, Logic.isManageable(bundle, own: own),
                  let url = app.bundleURL, url.pathExtension == "app" else { continue }
            // With Accessibility only apps that really have an icon, otherwise a guess.
            guard hidden.contains(bundle) || (trusted ? known.contains(bundle)
                    : app.activationPolicy != .prohibited
                        && Logic.isLikelyMenuBarApp(bundle, hasDockIcon: app.activationPolicy == .regular))
            else { continue }
            let path = url.resolvingSymlinksInPath().path
            let agent = SystemItem.agents[bundle]
            rows[bundle] = AppRow(id: bundle, name: agent?.name ?? app.localizedName ?? bundle,
                                  icon: agent.map { Self.systemIcon($0.symbol) }
                                      ?? NSWorkspace.shared.icon(forFile: url.path), running: true,
                                  note: Logic.staysVisible(path: path) ? nil
                                      : "Not running from /Applications: macOS always hides it while collapsed")
        }
        for item in SystemItem.all where hidden.contains(item.id) || !trusted || known.contains(item.id) {
            rows[item.id] = AppRow(id: item.id, name: item.name, icon: Self.systemIcon(item.symbol),
                                   running: true, note: nil)
        }
        for bundle in hidden where rows[bundle] == nil {
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)
            rows[bundle] = AppRow(id: bundle, name: url?.deletingPathExtension().lastPathComponent ?? bundle,
                                  icon: NSWorkspace.shared.icon(forFile: url?.path ?? "/Applications"), running: false,
                                  note: "Not running")
        }
        let sorted = rows.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        hiddenRows = sorted.filter { hidden.contains($0.id) }
        visibleRows = sorted.filter { !hidden.contains($0.id) }
    }

    /// Grey tile with a white symbol, so that macOS items sit next to app icons without looking out of place.
    private static func systemIcon(_ symbol: String) -> NSImage {
        NSImage(size: NSSize(width: 64, height: 64), flipped: false) { rect in
            NSColor(white: 0.42, alpha: 1).setFill()
            NSBezierPath(roundedRect: rect.insetBy(dx: 5, dy: 5), xRadius: 13, yRadius: 13).fill()
            let style = NSImage.SymbolConfiguration(pointSize: 26, weight: .medium)
                .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
            guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(style) else { return true }
            let scale = min(1, 40 / max(image.size.width, image.size.height))
            let size = NSSize(width: image.size.width * scale, height: image.size.height * scale)
            image.draw(in: NSRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                                  width: size.width, height: size.height))
            return true
        }
    }

    // MARK: Mouse

    private func commandDragEnded() {
        guard MenuBarReader.isTrusted else { return }
        MenuBarReader.read { [weak self] items in
            guard let self = self else { return }
            let now = self.currentSides(items)
            let updated = Logic.applyDrag(before: self.sides, after: now, hidden: self.hidden)
            self.sides.merge(now) { _, new in new }
            self.remember(items)
            guard updated != self.hidden else { return }
            self.hidden = updated
            self.saveHidden()
            if self.folded { self.setFolded(true) }
        }
    }

    /// While icons are hidden, macOS ignores clicks on the clock.
    /// So lift the restriction briefly and repeat the click (or, without permission, only expand).
    private func menuBarClicked(at point: CGPoint) {
        guard folded, Date() > ignoreClicksUntil else { return }
        guard MenuBarReader.isTrusted else {
            if let screen = MenuBarMouse.screen(ofMenuBarPoint: point), point.x > screen.frame.maxX - 80 {
                setFolded(false)
            }
            return
        }
        guard MenuBarReader.clockFrames().contains(where: { point.x >= $0.minX - 6 && point.x <= $0.maxX + 24 })
        else { return }
        // Notification Center is open: the click already closes it.
        if openedClock, notificationCenterIsOpen() {
            openedClock = false
            return
        }
        openedClock = true
        ignoreClicksUntil = Date().addingTimeInterval(1)
        restriction.release()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { MenuBarMouse.click(at: point) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self, self.folded else { return }
            self.setFolded(true)
        }
    }

    private func notificationCenterIsOpen() -> Bool {
        let owners = Set(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.notificationcenterui")
            .map { $0.processIdentifier })
        let minimum = (NSScreen.screens.map { $0.frame.height }.min() ?? 0) / 2
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, owners.contains(pid),
                  let layer = window[kCGWindowLayer as String] as? Int, layer >= 0,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds) else { return false }
            return frame.height >= minimum
        }
    }
}
