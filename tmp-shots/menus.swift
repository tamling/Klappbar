// Temporary: an app with the given number of menus, to use up the menu bar.
import AppKit
let a = NSApplication.shared
a.setActivationPolicy(.regular)
let m = NSMenu()
for i in 0...Int(CommandLine.arguments[1])! {
    let e = NSMenuItem(title: "Menu\(i)", action: nil, keyEquivalent: ""); let s = NSMenu(title: "Menu\(i)")
    s.addItem(withTitle: "Entry", action: nil, keyEquivalent: ""); e.submenu = s; m.addItem(e)
}
a.mainMenu = m
let w = NSWindow(contentRect: NSRect(x: 100, y: 200, width: 400, height: 250), styleMask: [.titled], backing: .buffered, defer: false)
w.makeKeyAndOrderFront(nil)
a.activate(ignoringOtherApps: true)
a.run()
