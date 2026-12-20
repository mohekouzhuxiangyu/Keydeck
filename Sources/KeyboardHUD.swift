import SwiftUI
import AppKit

final class KeyboardHUDModel: ObservableObject {
    @Published var shortcut: Shortcut?
}

struct KeyboardHUDView: View {
    @ObservedObject var model: KeyboardHUDModel

    static let width: CGFloat = 452
    static let height: CGFloat = 244

    var body: some View {
        ZStack {
            if let shortcut = model.shortcut {
                background(for: shortcut)
                content(for: shortcut)
            }
        }
        .frame(width: Self.width, height: Self.height, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.18), Color.white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        )
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func background(for shortcut: Shortcut) -> some View {
        ZStack {
            VisualEffectBackground()

            LinearGradient(
                colors: [
                    Color(hex: 0x0C101A).opacity(0.88),
                    Color(hex: 0x101520).opacity(0.93),
                    Color(hex: 0x090C13).opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [shortcut.category.tint.opacity(0.18), shortcut.category.tint.opacity(0)],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
        }
    }

    private func content(for shortcut: Shortcut) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header(for: shortcut)
            KeyboardRowsView(highlights: KeyboardLayout.highlightedKeys(for: shortcut.keys))
                .padding(.top, 10)
            HUDLegendView()
                .padding(.top, 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private func header(for shortcut: Shortcut) -> some View {
        let tint = shortcut.category.tint
        return HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.18))
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(tint.opacity(0.38), lineWidth: 1)
                Image(systemName: shortcut.category.icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 6) {
                    Text(shortcut.title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.textPrimary)
                        .lineLimit(1)
                    Text(shortcut.category.railName)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(tint.opacity(0.14)))
                        .fixedSize()
                }
                Text(shortcut.detail)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 4) {
                Image(systemName: "keyboard")
                    .font(.system(size: 10, weight: .semibold))
                Text("按下试试")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(Palette.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Capsule().fill(Palette.accent.opacity(0.12)))
            .overlay(Capsule().strokeBorder(Palette.accent.opacity(0.24), lineWidth: 1))
            .fixedSize()
        }
        .frame(height: 30)
    }
}

private struct HUDLegendView: View {
    var body: some View {
        HStack(spacing: 5) {
            legendSwatch(isPrimary: true)
            Text("按下")
                .foregroundStyle(Palette.textSecondary)
            Spacer().frame(width: 8)
            legendSwatch(isPrimary: false)
            Text("或 · 左右任选一侧，按一边即可")
                .foregroundStyle(Palette.textSecondary)
        }
        .font(.system(size: 9.5, weight: .semibold))
        .frame(height: 14)
    }

    private func legendSwatch(isPrimary: Bool) -> some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(
                LinearGradient(
                    colors: isPrimary
                        ? [Color(hex: 0x6FA8FF), Color(hex: 0x3568E0)]
                        : [Color(hex: 0xFFC857).opacity(0.30), Color(hex: 0xFFC857).opacity(0.10)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(
                        isPrimary ? Color.white.opacity(0.55) : Color(hex: 0xFFC857).opacity(0.9),
                        style: StrokeStyle(lineWidth: 1, dash: isPrimary ? [] : [2.5, 1.8])
                    )
            )
            .frame(width: 15, height: 11)
    }
}

private struct KeyboardRowsView: View {
    let highlights: [String: KeyHighlight]

    private let keyHeight: CGFloat = 23
    private let gap: CGFloat = 3

    var body: some View {
        VStack(spacing: gap) {
            ForEach(Array(KeyboardLayout.rows.enumerated()), id: \.offset) { _, row in
                GeometryReader { geo in
                    let totalUnits = row.reduce(CGFloat.zero) { $0 + $1.units }
                    let unit = (geo.size.width - gap * CGFloat(max(row.count - 1, 0))) / totalUnits
                    HStack(spacing: gap) {
                        ForEach(row) { key in
                            KeyboardKeyView(spec: key, role: highlights[key.id])
                                .frame(width: key.units * unit, height: keyHeight)
                        }
                    }
                }
                .frame(height: keyHeight)
            }
        }
    }
}

private struct KeyboardKeyView: View {
    let spec: KeyboardKeySpec
    let role: KeyHighlight?

    private static let glyphKeys: Set<String> = ["⌘", "⌥", "⌃", "⇧", "←", "→", "↑", "↓", "⌫", "↩", "⇥", "⇪"]
    private static let alternateTint = Color(hex: 0xFFC857)

    private var isPrimary: Bool { role == .primary }
    private var isAlternate: Bool { role == .alternate }
    private var isActive: Bool { role != nil }

    var body: some View {
        Group {
            if let systemImage = spec.systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 8.5, weight: .semibold))
            } else {
                Text(spec.label)
                    .font(.system(size: fontSize, weight: isActive ? .bold : .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
        }
        .foregroundStyle(labelColor)
        .shadow(color: Color.black.opacity(isPrimary ? 0.28 : 0), radius: 1, x: 0, y: 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                .fill(keyFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                .strokeBorder(keyStroke, style: keyStrokeStyle)
        )
        .shadow(color: glowColor, radius: isPrimary ? 8 : isAlternate ? 4 : 0, x: 0, y: 0)
        .shadow(color: Color.black.opacity(isActive ? 0 : 0.28), radius: 0, x: 0, y: 1.5)
        .scaleEffect(isPrimary ? 1.045 : isAlternate ? 1.02 : 1)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: role)
    }

    private var labelColor: Color {
        if isPrimary { return .white }
        if isAlternate { return Color(hex: 0xFFE3AC) }
        return Palette.textSecondary.opacity(0.78)
    }

    private var keyFill: LinearGradient {
        let colors: [Color]
        if isPrimary {
            colors = [Color(hex: 0x6FA8FF), Color(hex: 0x4A82F5), Color(hex: 0x3568E0)]
        } else if isAlternate {
            colors = [Self.alternateTint.opacity(0.30), Self.alternateTint.opacity(0.12)]
        } else {
            colors = [Color.white.opacity(0.085), Color.white.opacity(0.038)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private var keyStroke: LinearGradient {
        let colors: [Color]
        if isPrimary {
            colors = [Color.white.opacity(0.78), Color.white.opacity(0.26)]
        } else if isAlternate {
            colors = [Self.alternateTint.opacity(0.95), Self.alternateTint.opacity(0.50)]
        } else {
            colors = [Color.white.opacity(0.10), Color.white.opacity(0.035)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private var keyStrokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: 1, lineCap: .round, dash: isAlternate ? [2.6, 1.9] : [])
    }

    private var glowColor: Color {
        if isPrimary { return Palette.accent.opacity(0.55) }
        if isAlternate { return Self.alternateTint.opacity(0.26) }
        return .clear
    }

    private var fontSize: CGFloat {
        if Self.glyphKeys.contains(spec.label) {
            return 10.5
        }
        return spec.label.count == 1 ? 9.5 : 7.5
    }
}
