import SwiftUI
import AppKit

extension Notification.Name {
    static let keydeckHidePanel = Notification.Name("keydeck.hidePanel")
}

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @FocusState private var searchFocused: Bool
    @State private var highlightedID: String?
    @State private var highlightWorkItem: DispatchWorkItem?

    var body: some View {
        HStack(spacing: 0) {
            SidebarRail()

            ScrollViewReader { proxy in
                contentArea(proxy: proxy)
            }
        }
        .background(PanelBackground())
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.20),
                            Color.white.opacity(0.05),
                            Color.white.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .preferredColorScheme(.dark)
        .onChange(of: store.searchFocusTick) { _ in
            focusSearchField()
        }
    }

    private func contentArea(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 20)

            SearchBar(searchFocused: $searchFocused)
                .padding(.top, 15)

            LegendRow()
                .padding(.top, 10)

            if store.shouldShowProgressCard {
                ProgressCard(onRandom: { pickRandom(proxy: proxy) })
                    .padding(.top, 13)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            shortcutScroll(proxy: proxy)
                .padding(.top, 12)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: store.filter) { _ in
            scrollToTop(proxy)
        }
        .onChange(of: store.trimmedQuery) { _ in
            scrollToTop(proxy)
        }
        .onChange(of: store.randomTick) { _ in
            pickRandom(proxy: proxy)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("KEYDECK")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(2.0)
                        .foregroundStyle(Palette.accent)
                    Circle()
                        .fill(Palette.textTertiary.opacity(0.65))
                        .frame(width: 3, height: 3)
                    Text(store.isSearching ? "SEARCH" : "MACBOOK SHORTCUTS")
                        .font(.system(size: 9.5, weight: .semibold))
                        .tracking(1.3)
                        .foregroundStyle(Palette.textTertiary)
                }

                Text(store.headerTitle)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(store.headerSubtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                PanelIconButton(
                    systemName: store.isPinned ? "pin.fill" : "pin",
                    help: store.isPinned ? "取消固定" : "固定侧边栏（失去焦点时不收起）",
                    active: store.isPinned
                ) {
                    store.isPinned.toggle()
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                }

                PanelIconButton(systemName: "xmark", help: "收起侧边栏（Esc）") {
                    NotificationCenter.default.post(name: .keydeckHidePanel, object: nil)
                }
            }
            .padding(.top, 2)
        }
    }

    private func shortcutScroll(proxy: ScrollViewProxy) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 9) {
                Color.clear
                    .frame(height: 0)
                    .id("listTop")

                if store.displayedShortcuts.isEmpty {
                    EmptyStateView(
                        kind: store.isSearching ? .search : .favorites,
                        onAction: {
                            if store.isSearching {
                                store.clearSearch()
                            } else {
                                store.selectFilter(.all)
                            }
                        }
                    )
                } else if store.showSectionHeaders {
                    ForEach(Array(store.displayedGroups.enumerated()), id: \.element.id) { index, group in
                        SectionHeader(
                            category: group.category,
                            done: store.doneCount(in: group.shortcuts),
                            total: group.shortcuts.count
                        )
                        .padding(.top, index == 0 ? 0 : 8)

                        ForEach(group.shortcuts) { shortcut in
                            shortcutCard(shortcut)
                        }
                    }
                } else {
                    ForEach(store.displayedShortcuts) { shortcut in
                        shortcutCard(shortcut)
                    }
                }

                Color.clear
                    .frame(height: 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func shortcutCard(_ shortcut: Shortcut) -> some View {
        ShortcutCard(
            shortcut: shortcut,
            isLearned: store.isLearned(shortcut.id),
            isFavorite: store.isFavorite(shortcut.id),
            isHighlighted: highlightedID == shortcut.id,
            onToggleLearned: {
                withAnimation(.easeOut(duration: 0.2)) {
                    store.toggleLearned(shortcut.id)
                }
                NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            },
            onToggleFavorite: {
                withAnimation(.easeOut(duration: 0.2)) {
                    store.toggleFavorite(shortcut.id)
                }
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        )
        .id(shortcut.id)
    }

    private func focusSearchField() {
        DispatchQueue.main.async {
            searchFocused = true
        }
    }

    private func scrollToTop(_ proxy: ScrollViewProxy) {
        highlightWorkItem?.cancel()
        highlightedID = nil
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo("listTop", anchor: .top)
            }
        }
    }

    private func pickRandom(proxy: ScrollViewProxy) {
        if store.isSearching {
            store.searchText = ""
        }
        if store.displayedShortcuts.isEmpty {
            store.selectFilter(.all)
        }
        let pool = store.displayedShortcuts
        guard !pool.isEmpty else { return }

        let unmastered = pool.filter { !store.isLearned($0.id) }
        guard let pick = (unmastered.isEmpty ? pool : unmastered).randomElement() else { return }

        highlightWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.22)) {
            highlightedID = pick.id
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.easeInOut(duration: 0.35)) {
                proxy.scrollTo(pick.id, anchor: .center)
            }
        }

        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)

        let work = DispatchWorkItem {
            if highlightedID == pick.id {
                withAnimation(.easeOut(duration: 0.3)) {
                    highlightedID = nil
                }
            }
        }
        highlightWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: work)
    }
}

struct SidebarRail: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(spacing: 0) {
            BrandMark()
                .padding(.top, 20)
                .padding(.bottom, 14)

            VStack(spacing: 4) {
                RailButton(filter: .all, title: "全部", icon: "square.grid.2x2.fill", tint: Palette.accent)
                RailButton(filter: .favorites, title: "收藏", icon: "star.fill", tint: Palette.amber)

                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 30, height: 1)
                    .padding(.vertical, 5)

                ForEach(CategoryID.allCases) { category in
                    RailButton(
                        filter: .category(category),
                        title: category.railName,
                        icon: category.icon,
                        tint: category.tint
                    )
                }
            }

            Spacer(minLength: 8)

            HotkeyHint()
        }
        .frame(width: 78)
        .frame(maxHeight: .infinity)
        .background(Color.black.opacity(0.20))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(0.065))
                .frame(width: 1)
        }
    }
}

struct BrandMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12.5, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x7DB4FF), Color(hex: 0x5A6CFF)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 40, height: 40)
                .shadow(color: Color(hex: 0x5A8CFF).opacity(0.45), radius: 12, x: 0, y: 5)

            RoundedRectangle(cornerRadius: 12.5, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.45), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .frame(width: 40, height: 40)

            Text("⌘")
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .offset(y: -0.5)
        }
        .help("Keydeck · MacBook 快捷键清单")
    }
}

struct RailButton: View {
    @EnvironmentObject var store: AppStore
    let filter: SidebarFilter
    let title: String
    let icon: String
    let tint: Color

    @State private var hovering = false

    private var isSelected: Bool {
        store.filter == filter
    }

    var body: some View {
        Button {
            store.selectFilter(filter)
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .frame(height: 18)
                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? tint : (hovering ? Palette.textPrimary : Palette.textSecondary.opacity(0.82)))
            .frame(width: 58, height: 47)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isSelected ? tint.opacity(0.16) : (hovering ? Color.white.opacity(0.065) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(isSelected ? tint.opacity(0.30) : Color.clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.16), value: hovering)
        .animation(.easeOut(duration: 0.2), value: isSelected)
        .help(filter.title)
        .accessibilityLabel(filter.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct HotkeyHint: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(spacing: 5) {
            Text(store.currentHotKey.title)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 7)
                .frame(height: 23)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.white.opacity(0.075))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                )

            Text("呼出侧栏")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Palette.textTertiary)
        }
        .padding(.bottom, 16)
        .help("全局快捷键：\(store.currentHotKey.readable)。可在菜单栏图标中更换组合。")
    }
}

struct SearchBar: View {
    @EnvironmentObject var store: AppStore
    var searchFocused: FocusState<Bool>.Binding

    @State private var clearHovering = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(searchFocused.wrappedValue ? Palette.accent : Palette.textSecondary)

            TextField("搜索快捷键、功能或按键…", text: $store.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13.5))
                .foregroundStyle(Palette.textPrimary)
                .focused(searchFocused)

            if !store.searchText.isEmpty {
                Button {
                    store.clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(clearHovering ? Palette.textPrimary : Palette.textTertiary)
                }
                .buttonStyle(.plain)
                .onHover { clearHovering = $0 }
                .help("清除搜索")
                .accessibilityLabel("清除搜索")
            } else {
                Text("⌘F")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.white.opacity(0.055))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(searchFocused.wrappedValue ? 0.075 : 0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    searchFocused.wrappedValue ? Palette.accent.opacity(0.65) : Color.white.opacity(0.08),
                    lineWidth: searchFocused.wrappedValue ? 1.5 : 1
                )
        )
        .shadow(color: searchFocused.wrappedValue ? Palette.accent.opacity(0.16) : .clear, radius: 10, x: 0, y: 0)
        .animation(.easeOut(duration: 0.18), value: searchFocused.wrappedValue)
    }
}

struct LegendRow: View {
    private let items: [(symbol: String, name: String)] = [
        ("⌘", "Command"),
        ("⌥", "Option"),
        ("⌃", "Control"),
        ("⇧", "Shift")
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 4) {
                    Text(item.symbol)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.textPrimary)
                        .frame(width: 18, height: 18)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(Color.white.opacity(0.075))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
                        )
                    Text(item.name)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct ProgressCard: View {
    @EnvironmentObject var store: AppStore
    let onRandom: () -> Void

    @State private var randomHovering = false

    var body: some View {
        let done = store.scopeDone
        let total = store.scopeTotal
        let progress = store.scopeProgress

        HStack(spacing: 14) {
            ProgressRing(progress: progress)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(store.progressTitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)

                    if progress >= 1 && total > 0 {
                        Label("全部掌握", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.mint)
                    }

                    Spacer(minLength: 4)

                    Button(action: onRandom) {
                        HStack(spacing: 4) {
                            Image(systemName: "shuffle")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text("随机一条")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(randomHovering ? Palette.textPrimary : Palette.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(randomHovering ? 0.13 : 0.075))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(randomHovering ? 0.18 : 0.08), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .onHover { randomHovering = $0 }
                    .disabled(total == 0)
                    .help("随机抽取一条快捷键并高亮显示")
                    .accessibilityLabel("随机抽取一条快捷键")
                }

                Text("已掌握 \(done) / \(total) 个")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(Palette.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.09))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Palette.accent, Palette.mint],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(0, proxy.size.width * min(max(progress, 0), 1)))
                    }
                }
                .frame(height: 5)
                .animation(.easeOut(duration: 0.35), value: progress)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Palette.accent.opacity(0.18),
                            Color(hex: 0x8B7CFF).opacity(0.07),
                            Color.white.opacity(0.035)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Palette.accent.opacity(0.35), Color.white.opacity(0.07)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

struct ProgressRing: View {
    let progress: Double
    var size: CGFloat = 52
    var lineWidth: CGFloat = 5.5

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [Color(hex: 0x6EA8FF), Color(hex: 0x5EEAD4)]),
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0 ? 1 : 0)

            Text("\(Int((progress * 100).rounded()))%")
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(width: size, height: size)
        .animation(.easeOut(duration: 0.35), value: progress)
    }
}

struct SectionHeader: View {
    let category: CategoryID
    let done: Int
    let total: Int

    private var isMastered: Bool {
        done == total && total > 0
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: category.icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(category.tint)
                .frame(width: 23, height: 23)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(category.tint.opacity(0.15))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(category.tint.opacity(0.22), lineWidth: 1)
                )

            Text(category.name)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.textPrimary.opacity(0.95))

            Text("\(done)/\(total)")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(isMastered ? Palette.mint : Palette.textSecondary)
                .monospacedDigit()
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill((isMastered ? Palette.mint : Color.white).opacity(isMastered ? 0.12 : 0.06))
                )

            Spacer(minLength: 0)

            if isMastered {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.mint)
            }
        }
        .frame(height: 26)
    }
}

struct ShortcutCard: View {
    let shortcut: Shortcut
    let isLearned: Bool
    let isFavorite: Bool
    let isHighlighted: Bool
    let onToggleLearned: () -> Void
    let onToggleFavorite: () -> Void

    @EnvironmentObject private var store: AppStore
    @State private var hovering = false
    @State private var checkHovering = false
    @State private var starHovering = false

    private var isHovered: Bool {
        hovering || store.hoveredShortcutID == shortcut.id
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: onToggleLearned) {
                Image(systemName: isLearned ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(isLearned ? Palette.mint : (checkHovering ? Palette.textPrimary : Color.white.opacity(0.30)))
                    .keydeckSymbolReplaceTransition()
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { checkHovering = $0 }
            .help(isLearned ? "标记为未掌握" : "标记为已掌握")
            .accessibilityLabel(isLearned ? "取消掌握 \(shortcut.title)" : "标记已掌握 \(shortcut.title)")

            VStack(alignment: .leading, spacing: 3) {
                Text(shortcut.title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(isLearned ? Palette.textPrimary.opacity(0.68) : Palette.textPrimary)
                    .lineLimit(1)

                Text(shortcut.detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.textSecondary.opacity(isLearned ? 0.74 : 1))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            KeycapRow(keys: shortcut.keys, dimmed: isLearned)
                .fixedSize()

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isFavorite ? Palette.amber : (starHovering ? Palette.textPrimary : Color.white.opacity(0.28)))
                    .keydeckSymbolReplaceTransition()
                    .frame(width: 24, height: 24)
                    .background(
                        Circle()
                            .fill(isFavorite ? Palette.amber.opacity(0.10) : Color.clear)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { starHovering = $0 }
            .help(isFavorite ? "取消收藏" : "收藏")
            .accessibilityLabel(isFavorite ? "取消收藏 \(shortcut.title)" : "收藏 \(shortcut.title)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlighted ? Palette.accent.opacity(0.17) : (isHovered ? Palette.cardHover : Palette.card))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isHighlighted ? Palette.accent.opacity(0.95) : (isHovered ? Color.white.opacity(0.14) : Color.white.opacity(0.065)),
                    lineWidth: isHighlighted ? 1.5 : 1
                )
        )
        .shadow(color: Color.black.opacity(isHovered ? 0.20 : 0), radius: 10, x: 0, y: 4)
        .shadow(color: Palette.accent.opacity(isHighlighted ? 0.22 : 0), radius: 12, x: 0, y: 0)
        .scaleEffect(isHighlighted ? 1.012 : 1)
        .animation(.easeOut(duration: 0.18), value: isHovered)
        .animation(.easeOut(duration: 0.25), value: isHighlighted)
        .onHover { isHovering in
            hovering = isHovering
            if isHovering {
                store.setHovered(shortcut.id)
            } else {
                store.clearHover(if: shortcut.id)
            }
        }
    }
}

enum EmptyKind {
    case search
    case favorites
}

struct EmptyStateView: View {
    let kind: EmptyKind
    let onAction: () -> Void

    @State private var buttonHovering = false

    private var icon: String {
        kind == .search ? "magnifyingglass" : "star"
    }

    private var title: String {
        kind == .search ? "没有找到相关快捷键" : "收藏夹还是空的"
    }

    private var message: String {
        switch kind {
        case .search:
            return "换个关键词试试，比如「复制」「截图」，或者直接输入 ⌘ C。"
        case .favorites:
            return "点击任意快捷键右侧的星标，常用内容就会集中出现在这里。"
        }
    }

    private var actionTitle: String {
        kind == .search ? "清除搜索" : "浏览全部快捷键"
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Palette.accent.opacity(0.10))
                    .frame(width: 68, height: 68)
                    .overlay(
                        Circle()
                            .strokeBorder(Palette.accent.opacity(0.16), lineWidth: 1)
                    )

                Image(systemName: icon)
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(Palette.accent)
            }
            .padding(.bottom, 4)

            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Palette.textPrimary)

            Text(message)
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .frame(maxWidth: 280)

            Button(action: onAction) {
                Text(actionTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(buttonHovering ? Palette.accent : Palette.accent.opacity(0.85))
                    )
                    .shadow(color: Palette.accent.opacity(0.28), radius: 8, x: 0, y: 3)
            }
            .buttonStyle(.plain)
            .onHover { buttonHovering = $0 }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 54)
        .padding(.bottom, 30)
    }
}


private extension View {
    @ViewBuilder
    func keydeckSymbolReplaceTransition() -> some View {
        if #available(macOS 14.0, *) {
            self.contentTransition(.symbolEffect(.replace))
        } else {
            self
        }
    }
}
