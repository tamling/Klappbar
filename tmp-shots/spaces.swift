// Temporary: lists and adds desktops, dumps menu bar items.
import AppKit
import ApplicationServices
setbuf(stdout, nil)
let a = CommandLine.arguments
func attr(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
func kids(_ e: AXUIElement) -> [AXUIElement] { attr(e, "AXChildren") as? [AXUIElement] ?? [] }
func frame(_ e: AXUIElement) -> CGRect {
    var o = CGPoint.zero, z = CGSize.zero
    if let p = attr(e, "AXPosition"), let s = attr(e, "AXSize") { AXValueGetValue(p as! AXValue, .cgPoint, &o); AXValueGetValue(s as! AXValue, .cgSize, &z) }
    return CGRect(origin: o, size: z)
}
let sky = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
typealias Conn = @convention(c) () -> Int32
typealias Copy = @convention(c) (Int32) -> Unmanaged<CFArray>
let cid = unsafeBitCast(dlsym(sky, "SLSMainConnectionID"), to: Conn.self)()
func displays() -> [[String: Any]] { unsafeBitCast(dlsym(sky, "SLSCopyManagedDisplaySpaces"), to: Copy.self)(cid).takeRetainedValue() as! [[String: Any]] }
switch a[1] {
case "list":
    for s in NSScreen.screens { print("  screen", s.localizedName, s.frame) }
    for d in displays() {
        let cur = (d["Current Space"] as? [String: Any])?["ManagedSpaceID"] ?? "?"
        print("  display", d["Display Identifier"] ?? "?", "current", cur, "all", (d["Spaces"] as? [[String: Any]] ?? []).map { "\($0["ManagedSpaceID"] ?? "?")" })
    }
case "add":
    let dock = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")[0].processIdentifier)
    var n = 0
    func walk(_ e: AXUIElement, _ depth: Int) {
        let id = attr(e, "AXIdentifier") as? String ?? ""
        if depth < 9 && (id.hasPrefix("mc") || depth <= 2) && n < 1 { print("  ax", String(repeating: " ", count: depth), id, frame(e)) }
        if id == "mc.spaces.add" { print("  add", AXUIElementPerformAction(e, "AXPress" as CFString).rawValue); n += 1; usleep(800000) }
        if depth < 9 { kids(e).forEach { walk($0, depth + 1) } }
    }
    walk(dock, 0); print("  added", n)
case "items":
    for r in NSWorkspace.shared.runningApplications {
        guard let b = r.bundleIdentifier, b.contains("klappbar") || b == "com.apple.MenuBarAgent",
              let bar = attr(AXUIElementCreateApplication(r.processIdentifier), "AXExtrasMenuBar") else { continue }
        print("  item", b, kids(bar as! AXUIElement).map { let f = frame($0); return "\(Int(f.minX)),\(Int(f.minY)) w\(Int(f.width))" })
    }
case "extmain":
    var ids = [CGDirectDisplayID](repeating: 0, count: 4), n: UInt32 = 0
    CGGetActiveDisplayList(4, &ids, &n)
    let ext = ids.prefix(Int(n)).first { $0 != CGMainDisplayID() } ?? 0, old = CGMainDisplayID()
    var c: CGDisplayConfigRef?; CGBeginDisplayConfiguration(&c)
    CGConfigureDisplayOrigin(c, ext, 0, 0); CGConfigureDisplayOrigin(c, old, 1600, 0)
    print("  extmain", CGCompleteDisplayConfiguration(c, .forSession).rawValue)
case "mc":
    typealias Send = @convention(c) (CFString, Int32) -> Int32
    let f = dlsym(dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices", RTLD_NOW), "CoreDockSendNotification")
    print("  mc", f.map { unsafeBitCast($0, to: Send.self)("com.apple.expose.awake" as CFString, 0) } ?? -999)
default: break
}
