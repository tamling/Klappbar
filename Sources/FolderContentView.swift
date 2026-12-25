import AppKit
import SwiftUI

/// Dimensions of the three views; they determine the size of the window.
struct FolderLayout {
    static let margin: CGFloat = 14
    /// Height of the row with the Quit button below the apps.
    static let footer: CGFloat = 40
    let content: FolderContent
    let count: Int

    var columns: Int { count > 4 ? min(count, 4) : min(max(count, 1), 2) }

    var size: CGSize {
        switch content {
        case .grid:
            let lines = (count + columns - 1) / columns
            return CGSize(width: CGFloat(columns) * 92 + 16, height: CGFloat(lines) * 92 + 16 + Self.footer)
        case .list:
            return CGSize(width: 240, height: CGFloat(count) * 36 + 12 + Self.footer)
        case .fan, .automatic:
            return CGSize(width: 280, height: CGFloat(count) * 56 + Self.footer)
        }
    }

    /// Point in the window that should sit exactly below the folder icon.
    var anchorX: CGFloat {
        content == .fan ? size.width + Self.margin - 29 : size.width / 2 + Self.margin
    }
}

struct FolderContentView: View {
    let rows: [AppRow]
    let layout: FolderLayout
    let height: CGFloat
    let open: (String) -> Void
    let quit: () -> Void

    var body: some View {
        framed
            .frame(width: layout.size.width, height: height)
            .padding(FolderLayout.margin)
    }

    @ViewBuilder
    private var framed: some View {
        if layout.content == .fan {
            stacked
        } else {
            stacked
                .background(RoundedRectangle(cornerRadius: 16).fill(.regularMaterial))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color.black.opacity(0.35), radius: 8, x: 0, y: 4)
        }
    }

    /// The Quit button stays in view even if the apps have to scroll.
    private var stacked: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) { items }
            if layout.content != .fan { Divider() }
            QuitItem(content: layout.content, quit: quit)
                .frame(height: FolderLayout.footer - (layout.content == .fan ? 0 : 1))
        }
    }

    @ViewBuilder
    private var items: some View {
        switch layout.content {
        case .grid:
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(92), spacing: 0), count: layout.columns), spacing: 0) {
                ForEach(rows) { row in FolderItem(row: row, content: .grid, open: open) }
            }
            .padding(8)
        case .list:
            VStack(spacing: 0) {
                ForEach(rows) { row in FolderItem(row: row, content: .list, open: open) }
            }
            .padding(6)
        case .fan, .automatic:
            VStack(spacing: 0) {
                ForEach(rows) { row in FolderItem(row: row, content: .fan, open: open) }
            }
        }
    }
}

private struct FolderItem: View {
    let row: AppRow
    let content: FolderContent
    let open: (String) -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: { open(row.id) }) { label }
            .buttonStyle(.plain)
            .onHover { hovered = $0 }
            .help(row.name)
    }

    @ViewBuilder
    private var label: some View {
        switch content {
        case .grid:
            VStack(spacing: 6) {
                icon(48)
                Text(row.name).font(.system(size: 11)).lineLimit(1)
            }
            .foregroundColor(hovered ? .white : .primary)
            .frame(width: 88, height: 88)
            .background(highlight)
        case .list:
            HStack(spacing: 10) {
                icon(22)
                Text(row.name).font(.system(size: 13)).lineLimit(1)
                Spacer()
            }
            .foregroundColor(hovered ? .white : .primary)
            .padding(.horizontal, 8)
            .frame(height: 36)
            .background(highlight)
        case .fan, .automatic:
            HStack(spacing: 10) {
                Spacer()
                Text(row.name).font(.system(size: 13)).lineLimit(1)
                    .foregroundColor(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(hovered ? Color.accentColor : Color.black.opacity(0.75)))
                icon(46)
            }
            .padding(.trailing, 6)
            .frame(height: 56)
        }
    }

    private func icon(_ side: CGFloat) -> some View {
        Image(nsImage: row.icon).resizable()
            .frame(width: side, height: side)
            .opacity(row.running ? 1 : 0.45)
            .contentShape(Rectangle())
    }

    private var highlight: some View {
        RoundedRectangle(cornerRadius: 8).fill(hovered ? Color.accentColor : Color.black.opacity(0.001))
    }
}

private struct QuitItem: View {
    let content: FolderContent
    let quit: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: quit) { label }
            .buttonStyle(.plain)
            .onHover { hovered = $0 }
    }

    @ViewBuilder
    private var label: some View {
        switch content {
        case .grid:
            Text("Quit Klappbar").font(.system(size: 11)).lineLimit(1)
                .foregroundColor(hovered ? .white : .primary)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(highlight)
                .padding(.horizontal, 8)
        case .list:
            HStack(spacing: 10) {
                Image(systemName: "power").frame(width: 22)
                Text("Quit Klappbar").font(.system(size: 13)).lineLimit(1)
                Spacer()
            }
            .foregroundColor(hovered ? .white : .primary)
            .padding(.horizontal, 8)
            .frame(height: 30)
            .background(highlight)
            .padding(.horizontal, 6)
        case .fan, .automatic:
            HStack(spacing: 10) {
                Spacer()
                Text("Quit Klappbar").font(.system(size: 13)).lineLimit(1)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(fanFill))
                Image(systemName: "power").font(.system(size: 13, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(fanFill))
                    .frame(width: 46)
            }
            .foregroundColor(.white)
            .padding(.trailing, 6)
        }
    }

    private var fanFill: Color { hovered ? Color.accentColor : Color.black.opacity(0.75) }

    private var highlight: some View {
        RoundedRectangle(cornerRadius: 8).fill(hovered ? Color.accentColor : Color.black.opacity(0.001))
    }
}

/// Borderless, transparent window below the folder icon.
final class FolderPanel: NSPanel {
    var onClose: (() -> Void)?

    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) { onClose?() }

    static func make() -> FolderPanel {
        let panel = FolderPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return panel
    }
}
