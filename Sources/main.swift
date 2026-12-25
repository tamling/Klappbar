import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let model = Model()
    private let updates = UpdateChecker()
    private let popover = NSPopover()
    private let panel = FolderPanel.make()
    private var item: NSStatusItem!
    private var modelObserver: AnyCancellable?
    private var clickMonitors: [Any] = []
    private var closedByClickAt = Date.distantPast

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "KlappbarPfeil"
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.toolTip = "Klappbar"
        updateIcon()

        popover.behavior = .transient
        popover.delegate = self
        // Set a fixed size up front: if the window only grows after opening, it sticks out of the top of the screen.
        let selection = NSHostingController(rootView: PanelView(model: model))
        selection.sizingOptions = []
        popover.contentViewController = selection
        popover.contentSize = PanelView.size
        panel.onClose = { [weak self] in self?.closeFolder() }

        model.arrow = { [weak self] in
            guard let window = self?.item.button?.window, let screen = window.screen else { return nil }
            return (x: Double(window.frame.midX), screen: Double(screen.frame.minX)...Double(screen.frame.maxX))
        }
        model.chooseFolderColor = { [weak self] in self?.showColorPanel() }
        model.onTrusted = { [weak self] in
            guard let self = self, !self.model.hasHiddenApps, !self.popover.isShown else { return }
            self.showSelection()
        }
        // The notification arrives before the change, so draw in the next run loop pass.
        modelObserver = model.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateIcon() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self else { return }
            self.model.refresh()
            let isAsking = self.model.requestTrustOnce()
            if self.model.hasHiddenApps {
                self.model.setFolded(true)
            } else if !isAsking {
                // The selection would cover macOS's permission dialog; it opens once the permission is granted.
                self.showSelection()
            }
        }
    }

    // MARK: Icon

    private func updateIcon() {
        let icons = model.hiddenRows.prefix(3).map { $0.icon }
        if model.display == .stack, !icons.isEmpty {
            item.button?.image = Self.stackImage(Array(icons))
        } else {
            item.button?.image = NSImage(systemSymbolName: "folder.fill", accessibilityDescription: "Klappbar")
        }
    }

    private static func stackImage(_ icons: [NSImage]) -> NSImage {
        let side: CGFloat = 18
        let step: CGFloat = 4
        let size = NSSize(width: side + step * CGFloat(icons.count - 1), height: side)
        return NSImage(size: size, flipped: false) { _ in
            // The first icon is in front.
            for (index, icon) in icons.enumerated().reversed() {
                icon.draw(in: NSRect(x: CGFloat(index) * step, y: 0, width: side, height: side))
            }
            return true
        }
    }

    // MARK: Clicks

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let wasOpen = panel.isVisible || Date().timeIntervalSince(closedByClickAt) < 0.5
        closeFolder()
        if popover.isShown {
            popover.performClose(nil)
        } else if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else if !wasOpen {
            if model.hasHiddenApps { showFolder() } else { showSelection() }
        }
    }

    // MARK: Folder content

    private func showFolder() {
        guard let window = item.button?.window, let screen = window.screen ?? NSScreen.main else { return }
        model.refresh()
        let rows = model.hiddenRows
        let layout = FolderLayout(content: Logic.resolve(model.content, count: rows.count), count: rows.count)
        let margin = FolderLayout.margin
        let top = window.frame.minY + margin - 4
        let height = min(layout.size.height, top - screen.visibleFrame.minY - 2 * margin)
        let size = NSSize(width: layout.size.width + 2 * margin, height: height + 2 * margin)
        let x = min(max(window.frame.midX - layout.anchorX, screen.frame.minX), screen.frame.maxX - size.width)

        panel.contentView = NSHostingView(rootView: FolderContentView(rows: rows, layout: layout, height: height, open: {
            [weak self] bundle in
            self?.closeFolder()
            self?.model.open(bundle)
        }, quit: { [weak self] in self?.model.quit() }))
        panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        panel.makeKeyAndOrderFront(nil)
        watchClicksOutside()
    }

    private func closeFolder() {
        clickMonitors.forEach { NSEvent.removeMonitor($0) }
        clickMonitors = []
        panel.orderOut(nil)
    }

    private func watchClicksOutside() {
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            self?.closedByClickAt = Date()
            self?.closeFolder()
        }) { clickMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            if let self = self, event.window !== self.panel, event.window !== self.item.button?.window {
                self.closeFolder()
            }
            return event
        }) { clickMonitors.append(local) }
    }

    // MARK: Menu and selection

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem.sectionHeader(title: "Display as"))
        for display in FolderDisplay.allCases {
            add(display.title, #selector(chooseDisplay(_:)), to: menu, value: display.rawValue, on: model.display == display)
        }
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem.sectionHeader(title: "View content as"))
        for content in FolderContent.allCases {
            add(content.title, #selector(chooseContent(_:)), to: menu, value: content.rawValue, on: model.content == content)
        }
        menu.addItem(NSMenuItem.separator())
        add("Choose Apps…", #selector(chooseApps), to: menu)
        if model.hasHiddenApps {
            add(model.folded ? "Expand Icons" : "Collapse Icons", #selector(toggleFold), to: menu)
        }
        add("Repair Menu Bar", #selector(repairMenuBar), to: menu)
        menu.addItem(NSMenuItem.separator())
        add("About Klappbar", #selector(showAbout), to: menu)
        add("Check for Updates…", #selector(checkForUpdates), to: menu)
        add("Quit Klappbar", #selector(quit), to: menu)
        // Only attach it for this click, otherwise a left click would open the menu too.
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    private func add(_ title: String, _ action: Selector, to menu: NSMenu, value: String? = nil, on: Bool = false) {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.representedObject = value
        entry.state = on ? .on : .off
        menu.addItem(entry)
    }

    @objc private func chooseDisplay(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String, let display = FolderDisplay(rawValue: value) else { return }
        model.display = display
    }

    @objc private func chooseContent(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String, let content = FolderContent(rawValue: value) else { return }
        model.content = content
    }

    @objc private func toggleFold() { model.toggle() }

    @objc private func chooseApps() {
        // Only once the menu is fully closed, otherwise the window closes again right away.
        DispatchQueue.main.async { [weak self] in self?.showSelection() }
    }

    @objc private func repairMenuBar() {
        // Only once the menu is fully closed, because the process that shows the menu bar goes away.
        DispatchQueue.main.async { MenuBarRepair.restart() }
    }

    @objc private func quit() { model.quit() }

    @objc private func checkForUpdates() { updates.check() }

    @objc private func showAbout() {
        // As with the selection: only once the menu is fully closed.
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            // macOS adds the icon, name, version and copyright from Info.plist itself.
            NSApp.orderFrontStandardAboutPanel(options: [.credits: Self.credits])
        }
    }

    private static let credits: NSAttributedString = {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor, .paragraphStyle: centered,
        ]
        let text = NSMutableAttributedString()
        func append(_ string: String, link: String? = nil) {
            var attributes = base
            if let link = link { attributes[.link] = URL(string: link) }
            text.append(NSAttributedString(string: string, attributes: attributes))
        }
        append("Free software under the ")
        append("GPL-3.0", link: "https://github.com/tamling/Klappbar/blob/main/LICENSE")
        append(".\nComes without any warranty.\nContains code from ")
        append("Hidden Bar", link: "https://github.com/consolelabs/hidden")
        append(" (")
        append("MIT", link: "https://github.com/tamling/Klappbar/blob/main/LICENSE-HiddenBar.txt")
        append(").\n")
        append("Source code on GitHub", link: "https://github.com/tamling/Klappbar")
        return text
    }()

    private func showSelection() {
        guard let button = item.button else { return }
        model.refresh()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    // MARK: Color of the folder

    private func showColorPanel() {
        guard let window = popover.contentViewController?.view.window, let screen = window.screen else { return }
        let colors = NSColorPanel.shared
        colors.showsAlpha = false
        colors.isContinuous = true
        // No target while the current color is set, so that only the user's choice counts as a change.
        colors.setTarget(nil)
        colors.color = model.folderColor.nsColor
        colors.setTarget(self)
        colors.setAction(#selector(colorChanged(_:)))
        NotificationCenter.default.removeObserver(self, name: NSWindow.willCloseNotification, object: colors)
        NotificationCenter.default.addObserver(self, selector: #selector(colorPanelCloses),
                                               name: NSWindow.willCloseNotification, object: colors)
        // A transient popover would close with the first click into the color picker.
        popover.behavior = .applicationDefined
        colors.level = NSWindow.Level(rawValue: window.level.rawValue + 1)
        let left = window.frame.minX - colors.frame.width - 8
        colors.setFrameTopLeftPoint(NSPoint(x: left >= screen.visibleFrame.minX ? left : window.frame.maxX + 8,
                                            y: window.frame.maxY - 16))
        colors.makeKeyAndOrderFront(nil)
    }

    @objc private func colorChanged(_ sender: NSColorPanel) {
        guard let color = FolderColor(sender.color), color != model.folderColor else { return }
        model.folderColor = color
    }

    @objc private func colorPanelCloses() { popover.behavior = .transient }

    func popoverDidClose(_ notification: Notification) {
        popover.behavior = .transient
        if NSColorPanel.sharedColorPanelExists { NSColorPanel.shared.close() }
    }

    /// While the color picker is open, the popover no longer closes by itself when the user clicks elsewhere.
    func applicationDidResignActive(_ notification: Notification) {
        if popover.isShown, popover.behavior == .applicationDefined { popover.performClose(nil) }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
