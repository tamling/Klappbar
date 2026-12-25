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

enum Logic {
    /// macOS's own items (clock, Wi-Fi, Control Center) cannot be hidden per app.
    static func isManageable(_ bundle: String, own: String) -> Bool {
        bundle != own && !bundle.hasPrefix("com.apple.")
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

    /// "Automatic": a fan for a few apps, otherwise a grid.
    static func resolve(_ content: FolderContent, count: Int) -> FolderContent {
        content == .automatic ? (count <= 5 ? .fan : .grid) : content
    }

    /// While collapsed, macOS 27 only keeps apps visible that run from /Applications.
    static func staysVisible(path: String) -> Bool {
        ["/Applications/", "/System/", "/usr/", "/Library/Apple/"].contains { path.hasPrefix($0) }
    }
}
