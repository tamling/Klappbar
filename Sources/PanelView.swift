import AppKit
import SwiftUI

/// Folder shape as in Finder: rounded area with a tab at the top left.
struct FolderShape: Shape {
    var tabWidth: CGFloat = 132
    var tabHeight: CGFloat = 28
    var radius: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        let left = rect.minX, right = rect.maxX, top = rect.minY, bottom = rect.maxY
        let edge = top + tabHeight
        var path = Path()
        path.move(to: CGPoint(x: left, y: top + radius))
        path.addQuadCurve(to: CGPoint(x: left + radius, y: top), control: CGPoint(x: left, y: top))
        path.addLine(to: CGPoint(x: left + tabWidth - 12, y: top))
        path.addCurve(to: CGPoint(x: left + tabWidth + 16, y: edge),
                      control1: CGPoint(x: left + tabWidth + 4, y: top),
                      control2: CGPoint(x: left + tabWidth, y: edge))
        path.addLine(to: CGPoint(x: right - radius, y: edge))
        path.addQuadCurve(to: CGPoint(x: right, y: edge + radius), control: CGPoint(x: right, y: edge))
        path.addLine(to: CGPoint(x: right, y: bottom - radius))
        path.addQuadCurve(to: CGPoint(x: right - radius, y: bottom), control: CGPoint(x: right, y: bottom))
        path.addLine(to: CGPoint(x: left + radius, y: bottom))
        path.addQuadCurve(to: CGPoint(x: left, y: bottom - radius), control: CGPoint(x: left, y: bottom))
        path.closeSubpath()
        return path
    }
}

struct FolderView: View {
    let title: String
    let rows: [AppRow]
    let visible: Bool
    let color: FolderColor
    let setVisible: (Bool, String) -> Void

    @Environment(\.colorScheme) private var colorScheme

    private let columns = [GridItem(.adaptive(minimum: 74, maximum: 90), spacing: 6)]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(title).font(.system(size: 12, weight: .semibold))
                Text("\(rows.count)").font(.system(size: 11)).opacity(0.85)
            }
            .padding(.leading, 14)
            .frame(height: 28)

            if rows.isEmpty {
                Text("No Apps").font(.system(size: 12)).opacity(0.8)
                    .frame(maxWidth: .infinity, minHeight: 70)
            } else {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(rows) { row in tile(row) }
                }
                .padding(12)
            }
        }
        .foregroundColor(visible ? .primary : color.ink)
        .background(FolderShape().fill(fill))
    }

    private var fill: LinearGradient {
        let colors: [Color] = visible
            ? [Color.primary.opacity(0.11), Color.primary.opacity(0.06)]
            : color.gradient
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private func tile(_ row: AppRow) -> some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                Image(nsImage: row.icon).resizable()
                    .frame(width: 44, height: 44)
                    .saturation(row.running ? 1 : 0.2)
                    .opacity(row.running ? 1 : 0.7)
                    .shadow(color: Color.black.opacity(0.25), radius: 2, x: 0, y: 1)
                if row.running && row.note != nil {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.orange)
                        .background(Circle().fill(Color.white).padding(2))
                }
            }
            Text(row.name).font(.system(size: 11)).lineLimit(1)
            Toggle(row.name, isOn: Binding(get: { visible }, set: { setVisible($0, row.id) }))
                .toggleStyle(.switch)
                .labelsHidden()
                .controlSize(.mini)
                // The system's switch is see-through when off and would get lost on the folder's color.
                .background(Capsule().fill(visible ? Color.clear : Color(red: 0.01, green: 0.1, blue: 0.25).opacity(0.5)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(!visible && color.isDark ? 0.6 : 0))
                    .allowsHitTesting(false))
                // The folder has the same color in dark mode, so its switches must look the same too.
                .environment(\.colorScheme, visible ? colorScheme : .light)
        }
        .frame(maxWidth: .infinity)
        .help(row.note.map { "\(row.name): \($0)" } ?? row.name)
    }
}

/// Traffic light for permissions and requirements. Shape and text say the same as the color.
struct StatusView: View {
    let checks: [Check]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(checks) { check in
                HStack(spacing: 6) {
                    symbol(check.state)
                    Text(check.text).font(.system(size: 11))
                }
                .help(check.help)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func symbol(_ state: Check.State) -> some View {
        switch state {
        case .good: return Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
        case .limited: return Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.yellow)
        case .bad: return Image(systemName: "xmark.octagon.fill").foregroundColor(.red)
        }
    }
}

struct PanelView: View {
    static let size = CGSize(width: 380, height: 600)
    @ObservedObject var model: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Klappbar").font(.system(size: 15, weight: .semibold))
                Spacer()
                Button(model.folded ? "Expand" : "Collapse") { model.toggle() }
                    .disabled(!model.folded && !model.hasHiddenApps)
            }
            if let message = model.message {
                Text(message).font(.caption).foregroundColor(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollView {
                VStack(spacing: 14) {
                    FolderView(title: "Hidden", rows: model.hiddenRows, visible: false,
                               color: model.folderColor, setVisible: model.setVisible)
                        .overlay(alignment: .topTrailing) { colorButtons }
                    FolderView(title: "Visible", rows: model.visibleRows, visible: true,
                               color: model.folderColor, setVisible: model.setVisible)
                }
                .animation(.easeInOut(duration: 0.25), value: model.hiddenRows.map { $0.id })
            }
            StatusView(checks: model.checks)
            if !model.trusted {
                HStack(alignment: .top) {
                    Text("Shows exactly the apps with an icon, opens their menus and allows ⌘-dragging. "
                         + "Already switched on? Remove Klappbar from the list there and add it again.")
                        .font(.caption).foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button("Allow Accessibility…") { model.requestTrust() }
                }
            }
            HStack {
                Toggle("Open at Login", isOn: Binding(
                    get: { model.startsAtLogin }, set: { model.setStartsAtLogin($0) }))
                    .toggleStyle(.checkbox)
                Spacer()
                Button("Quit") { model.quit() }
            }
        }
        .padding(16)
        .frame(width: Self.size.width, height: Self.size.height)
    }

    /// Next to the folder's tab, where the folder itself leaves room.
    private var colorButtons: some View {
        HStack(spacing: 6) {
            if model.folderColor != .standard {
                Button("Reset") { model.resetFolderColor() }
                    .help("Back to the standard color")
            }
            Button("Color…") { model.chooseFolderColor() }
                .help("Choose the color of this folder")
        }
        .controlSize(.small)
        .frame(height: 24, alignment: .top)
    }
}
