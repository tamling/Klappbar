import AppKit
import ApplicationServices
setbuf(stdout, nil)
let a = CommandLine.arguments
func num(_ i: Int) -> Double { Double(a[i])! }
func mouse(_ t: CGEventType, _ x: Double, _ y: Double, _ b: CGMouseButton = .left, cmd: Bool = false) {
    let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: b)
    if cmd { e?.flags = .maskCommand }
    e?.post(tap: .cghidEventTap); usleep(60000)
}
func attr(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
switch a[1] {
case "wall": for s in NSScreen.screens { try! NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: a[2]), for: s, options: [:]) }
case "trust": print("trusted", AXIsProcessTrusted())
case "screen": for s in NSScreen.screens { print("screen", s.frame, s.visibleFrame, s.backingScaleFactor) }
case "hidpi":
    let o = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
    let all = CGDisplayCopyAllDisplayModes(CGMainDisplayID(), o) as! [CGDisplayMode]
    for m in all { print("mode", m.width, m.height, m.pixelWidth, m.pixelHeight) }
    if let m = all.filter({ $0.pixelWidth == 2 * $0.width && $0.width >= 1000 }).min(by: { $0.width < $1.width }) {
        var c: CGDisplayConfigRef?; CGBeginDisplayConfiguration(&c)
        CGConfigureDisplayWithDisplayMode(c, CGMainDisplayID(), m, nil)
        print("set", m.width, CGCompleteDisplayConfiguration(c, .permanently).rawValue)
    }
case "pos":
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: a[2]) {
        guard let bar = attr(AXUIElementCreateApplication(app.processIdentifier), "AXExtrasMenuBar"),
              let kids = attr(bar as! AXUIElement, "AXChildren") as? [AXUIElement], let k = kids.first,
              let p = attr(k, "AXPosition"), let s = attr(k, "AXSize") else { continue }
        var o = CGPoint.zero, z = CGSize.zero
        AXValueGetValue(p as! AXValue, .cgPoint, &o); AXValueGetValue(s as! AXValue, .cgSize, &z)
        print(Int(o.x + z.width / 2), Int(o.y + z.height / 2))
    }
case "apps": for r in NSWorkspace.shared.runningApplications where r.activationPolicy != .prohibited { print("app", r.bundleIdentifier ?? "-", r.localizedName ?? "-") }
case "left": mouse(.mouseMoved, num(2), num(3)); mouse(.leftMouseDown, num(2), num(3)); mouse(.leftMouseUp, num(2), num(3))
case "right": mouse(.mouseMoved, num(2), num(3)); mouse(.rightMouseDown, num(2), num(3), .right); mouse(.rightMouseUp, num(2), num(3), .right)
case "move": mouse(.mouseMoved, num(2), num(3))
case "key": for _ in 0..<Int(num(3)) { for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(num(2)), keyDown: d)?.post(tap: .cghidEventTap); usleep(60000) } }
case "cmddrag":
    let y = num(3), x1 = num(2), x2 = num(4)
    CGEvent(keyboardEventSource: nil, virtualKey: 55, keyDown: true)?.post(tap: .cghidEventTap); usleep(200000)
    mouse(.mouseMoved, x1, y, cmd: true); mouse(.leftMouseDown, x1, y, cmd: true); usleep(300000)
    for s in 1...25 { mouse(.leftMouseDragged, x1 + (x2 - x1) * Double(s) / 25, y, cmd: true) }
    usleep(400000); mouse(.leftMouseUp, x2, y, cmd: true)
    CGEvent(keyboardEventSource: nil, virtualKey: 55, keyDown: false)?.post(tap: .cghidEventTap)
default: break
}
