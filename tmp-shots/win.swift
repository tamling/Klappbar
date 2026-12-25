// Temporary: one titled window on the given screen, on the desktop that is current there.
import AppKit
let a = NSApplication.shared
a.setActivationPolicy(.regular)
let s = NSScreen.screens[min(Int(CommandLine.arguments[1])!, NSScreen.screens.count - 1)]
let w = NSWindow(contentRect: NSRect(x: s.frame.minX + 100, y: s.frame.minY + 200, width: 400, height: 250), styleMask: [.titled, .closable], backing: .buffered, defer: false)
w.title = CommandLine.arguments[2]
w.makeKeyAndOrderFront(nil)
if CommandLine.arguments.count > 3 { w.collectionBehavior = .fullScreenPrimary; w.styleMask.insert(.resizable); DispatchQueue.main.asyncAfter(deadline: .now() + 1) { w.toggleFullScreen(nil) } }
a.activate(ignoringOtherApps: true)
a.run()
