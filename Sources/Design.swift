import SwiftUI
import AppKit

enum Palette {
    static let textPrimary = Color(hex: 0xF5F7FB)
    static let textSecondary = Color(hex: 0x9AA5B8)
    static let textTertiary = Color(hex: 0x6F7B8F)
    static let accent = Color(hex: 0x6EA8FF)
    static let accentDeep = Color(hex: 0x4F7DFF)
    static let mint = Color(hex: 0x5EEAD4)
    static let amber = Color(hex: 0xFFC857)
    static let card = Color.white.opacity(0.05)
    static let cardHover = Color.white.opacity(0.082)
    static let hairline = Color.white.opacity(0.08)
}

struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct PanelBackground: View {
    var body: some View {
        ZStack {
            VisualEffectBackground()

            LinearGradient(
                colors: [
                    Color(hex: 0x0D111B).opacity(0.86),
                    Color(hex: 0x101520).opacity(0.90),
                    Color(hex: 0x0A0D14).opacity(0.93)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x3B82F6).opacity(0.22), Color(hex: 0x3B82F6).opacity(0.0)],
                center: UnitPoint(x: 0.95, y: 0.0),
                startRadius: 0,
                endRadius: 340
            )

            RadialGradient(
                colors: [Color(hex: 0x2DD4BF).opacity(0.10), Color(hex: 0x2DD4BF).opacity(0.0)],
                center: UnitPoint(x: 0.98, y: 1.0),
                startRadius: 0,
                endRadius: 260
            )
        }
        .ignoresSafeArea()
    }
}

struct KeycapView: View {
    let label: String
    var compact: Bool = false

    var body: some View {
        Text(label)
            .font(.system(size: compact ? 11.5 : 12.5, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(hex: 0x172033))
            .lineLimit(1)
            .padding(.horizontal, horizontalPadding)
            .frame(minWidth: compact ? 24 : 27, minHeight: compact ? 22 : 26)
            .background(
                RoundedRectangle(cornerRadius: compact ? 6 : 7, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFCFDFF), Color(hex: 0xDCE2EC)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.black.opacity(0.42), radius: 0, x: 0, y: 2)
                    .shadow(color: Color.black.opacity(0.22), radius: 3, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 6 : 7, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.white.opacity(0.20)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.7
                    )
            )
    }

    private var horizontalPadding: CGFloat {
        label.count <= 1 ? 0 : (compact ? 5 : 7)
    }
}

struct KeycapRow: View {
    let keys: [String]
    var dimmed: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                KeycapView(label: key)
            }
        }
        .opacity(dimmed ? 0.80 : 1)
    }
}

struct PanelIconButton: View {
    let systemName: String
    let help: String
    var active: Bool = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(active ? Palette.accent : (hovering ? Palette.textPrimary : Palette.textSecondary))
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(active ? Palette.accent.opacity(0.16) : (hovering ? Color.white.opacity(0.09) : Color.white.opacity(0.045)))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(active ? Palette.accent.opacity(0.35) : Color.white.opacity(0.07), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .help(help)
        .accessibilityLabel(help)
    }
}
