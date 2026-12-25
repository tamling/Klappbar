import AppKit
let a = NSApplication.shared
a.setActivationPolicy(.accessory)
let i = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
let img = NSImage(contentsOfFile: Bundle.main.path(forResource: "bar", ofType: "png")!)!
img.size = NSSize(width: 18, height: 18)
img.isTemplate = true
i.button?.image = img
let m = NSMenu()
m.autoenablesItems = false
for t in ["New Item", "Open Library", "Settings …"] { m.addItem(withTitle: t, action: nil, keyEquivalent: "") }
i.menu = m
a.run()
