import Foundation

/// Pure decision logic without AppKit, so that it can be tested on its own.
enum FolderDisplay: String, CaseIterable {
    case folder, stack
    var title: String { self == .folder ? "Folder" : "Stack" }
}

enum FolderContent: String, CaseIterable {
    case fan, grid, list, automatic
    var title: String {
        switch self {
        case .fan: return "Fan"
        case .grid: return "Grid"
        case .list: return "List"
        case .automatic: return "Automatic"
        }
    }
}

enum Side: Equatable { case left, right }

/// A menu bar item that belongs to macOS itself.
struct SystemItem {
    /// Number in macOS's visibility list (MBSystemItemIdentifier).
    let number: Int
    /// Accessibility identifier of the icon; Klappbar uses it like a bundle identifier.
    let id: String
    let name: String
    let symbol: String

    static let all: [SystemItem] = [
        SystemItem(number: 0, id: "com.apple.menuextra.battery", name: "Battery", symbol: "battery.100"),
        SystemItem(number: 1, id: "com.apple.menuextra.bluetooth", name: "Bluetooth", symbol: "dot.radiowaves.left.and.right"),
        SystemItem(number: 2, id: "com.apple.menuextra.clock", name: "Clock", symbol: "clock"),
        SystemItem(number: 3, id: "com.apple.menuextra.display", name: "Display", symbol: "display"),
        SystemItem(number: 4, id: "com.apple.menuextra.keyboard-brightness", name: "Keyboard Brightness", symbol: "light.max"),
        SystemItem(number: 5, id: "com.apple.menuextra.sound", name: "Sound", symbol: "speaker.wave.2.fill"),
        SystemItem(number: 6, id: "com.apple.menuextra.wifi", name: "Wi-Fi / LAN", symbol: "wifi"),
        SystemItem(number: 7, id: "com.apple.menuextra.screen-mirroring", name: "Screen Mirroring", symbol: "rectangle.on.rectangle"),
        SystemItem(number: 8, id: "com.apple.menuextra.controlcenter", name: "Control Center", symbol: "switch.2"),
    ]

    static func with(id: String) -> SystemItem? { all.first { $0.id == id } }

    /// Apple's background apps whose icons macOS hides like those of any other app.
    static let agents: [String: (name: String, symbol: String)] = [
        "com.apple.campo": ("Spotlight", "magnifyingglass"),
        "com.apple.TextInputMenuAgent": ("Input Menu", "keyboard"),
        "com.apple.systemuiserver": ("Time Machine & VPN", "clock.arrow.circlepath"),
    ]
}

enum Logic {
    /// The process that draws macOS's own items. Those are switched one by one, not through their process.
    static let menuBarAgent = "com.apple.MenuBarAgent"

    static func isManageable(_ bundle: String, own: String) -> Bool {
        ![own, menuBarAgent, "com.apple.controlcenter"].contains(bundle)
    }

    /// Without Accessibility nobody tells us which apps have an icon. Apps without a Dock icon
    /// are the best guess; ordinary Dock apps are left out.
    static func isLikelyMenuBarApp(_ bundle: String, hasDockIcon: Bool) -> Bool {
        bundle.hasPrefix("com.apple.") ? SystemItem.agents[bundle] != nil : !hasDockIcon
    }

    /// Unknown numbers are ignored by macOS, so future items stay visible.
    static func allowedSystemItems(hidden: Set<String>) -> [Int] {
        let off = Set(SystemItem.all.filter { hidden.contains($0.id) }.map { $0.number })
        return (0..<64).filter { !off.contains($0) }
    }

    /// All running apps except those switched off. Klappbar itself must always be included,
    /// otherwise the folder icon disappears.
    static func allowList(running: Set<String>, hidden: Set<String>, own: String) -> [String] {
        running.subtracting(hidden).union([own]).sorted()
    }

    /// An app only counts as "left of the folder" if all of its icons are on the left.
    /// Icons on other screens do not count.
    static func sides(items: [(bundle: String, midX: Double)], arrowX: Double,
                      screen: ClosedRange<Double>) -> [String: Side] {
        var result: [String: Side] = [:]
        for item in items where screen.contains(item.midX) {
            if item.midX > arrowX {
                result[item.bundle] = .right
            } else if result[item.bundle] == nil {
                result[item.bundle] = .left
            }
        }
        return result
    }

    /// Only changes apps whose icon crossed the folder while being dragged.
    /// This way a drag never overrides the switches of the other apps.
    static func applyDrag(before: [String: Side], after: [String: Side], hidden: Set<String>) -> Set<String> {
        var hidden = hidden
        for (bundle, side) in after {
            guard let old = before[bundle], old != side else { continue }
            if side == .left { hidden.insert(bundle) } else { hidden.remove(bundle) }
        }
        return hidden
    }

    /// Whether the briefly shown icon stays: as long as the menu is open, otherwise only
    /// briefly, or up to 15 seconds if the app shows a window instead of a menu.
    static func keepsRevealed(menuOpen: Bool, menuSeen: Bool, appActive: Bool, age: Double) -> Bool {
        if menuOpen { return age < 600 }
        if menuSeen { return false }
        return age < 2 || (appActive && age < 15)
    }

    /// "v1.10.0" becomes [1, 10, 0]; anything that is not a plain version number becomes nil.
    static func versionNumbers(_ version: String) -> [Int]? {
        let parts = (version.hasPrefix("v") ? String(version.dropFirst()) : version)
            .split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { part in part.allSatisfy { ("0"..."9").contains($0) } ? Int(part) : nil }
        return numbers.count == parts.count ? numbers : nil
    }

    /// Compares number by number, so 1.10.0 is newer than 1.9.0 and 1.5 is the same as 1.5.0.
    static func isNewer(_ version: String, than other: String) -> Bool {
        guard var left = versionNumbers(version), var right = versionNumbers(other) else { return false }
        while left.count < right.count { left.append(0) }
        while right.count < left.count { right.append(0) }
        return right.lexicographicallyPrecedes(left)
    }

    /// "Automatic": a fan for a few apps, otherwise a grid.
    static func resolve(_ content: FolderContent, count: Int) -> FolderContent {
        content == .automatic ? (count <= 5 ? .fan : .grid) : content
    }

    /// While collapsed, macOS 27 only keeps apps visible that run from /Applications.
    static func staysVisible(path: String) -> Bool {
        ["/Applications/", "/System/", "/usr/", "/Library/Apple/"].contains { path.hasPrefix($0) }
    }
}
