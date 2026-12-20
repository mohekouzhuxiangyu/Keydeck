import SwiftUI
import Combine
import AppKit

enum SidebarFilter: Hashable {
    case all
    case favorites
    case category(CategoryID)

    var title: String {
        switch self {
        case .all: return "快捷键清单"
        case .favorites: return "我的收藏"
        case .category(let category): return category.name
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .favorites: return "star.fill"
        case .category(let category): return category.icon
        }
    }

    var tint: Color {
        switch self {
        case .all: return Color(hex: 0x6EA8FF)
        case .favorites: return Color(hex: 0xFFC857)
        case .category(let category): return category.tint
        }
    }
}

final class AppStore: ObservableObject {
    @Published var filter: SidebarFilter = .all {
        didSet { if oldValue != filter { clearHover() } }
    }
    @Published var searchText: String = "" {
        didSet { if oldValue != searchText { clearHover() } }
    }
    @Published var hoveredShortcutID: String? = nil
    @Published private(set) var learnedIDs: Set<String>
    @Published private(set) var favoriteIDs: Set<String>
    @Published var isPinned: Bool {
        didSet { UserDefaults.standard.set(isPinned, forKey: Keys.pinned) }
    }
    @Published private(set) var selectedHotKeyID: String
    @Published var searchFocusTick: Int = 0
    @Published var randomTick: Int = 0

    let categories: [ShortcutCategory]
    let allShortcuts: [Shortcut]
    private let shortcutsByID: [String: Shortcut]

    private enum Keys {
        static let learned = "keydeck.learned"
        static let favorites = "keydeck.favorites"
        static let pinned = "keydeck.pinned"
        static let hotKey = "keydeck.hotkey"
    }

    init() {
        let defaults = UserDefaults.standard
        let categories = ShortcutCatalog.categories
        let all = categories.flatMap(\.shortcuts)
        let validIDs = Set(all.map(\.id))

        self.categories = categories
        self.allShortcuts = all
        self.shortcutsByID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        self.learnedIDs = Set((defaults.stringArray(forKey: Keys.learned) ?? []).filter(validIDs.contains))
        self.favoriteIDs = Set((defaults.stringArray(forKey: Keys.favorites) ?? []).filter(validIDs.contains))
        self.isPinned = defaults.object(forKey: Keys.pinned) == nil ? true : defaults.bool(forKey: Keys.pinned)

        let storedHotKey = defaults.string(forKey: Keys.hotKey) ?? HotKeyManager.defaultPreset.id
        self.selectedHotKeyID = HotKeyManager.preset(id: storedHotKey)?.id ?? HotKeyManager.defaultPreset.id

        self.searchText = ""
    }

    var currentHotKey: HotKeyManager.Preset {
        HotKeyManager.preset(id: selectedHotKeyID) ?? HotKeyManager.defaultPreset
    }

    var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isSearching: Bool {
        !trimmedQuery.isEmpty
    }

    var displayedShortcuts: [Shortcut] {
        if isSearching {
            return allShortcuts.filter { matches($0, query: trimmedQuery) }
        }
        switch filter {
        case .all:
            return allShortcuts
        case .favorites:
            return allShortcuts.filter { favoriteIDs.contains($0.id) }
        case .category(let category):
            return categories.first(where: { $0.id == category })?.shortcuts ?? []
        }
    }

    var displayedGroups: [ShortcutGroup] {
        if isSearching {
            return categories.compactMap { category in
                let items = displayedShortcuts.filter { $0.category == category.id }
                return items.isEmpty ? nil : ShortcutGroup(category: category.id, shortcuts: items)
            }
        }
        switch filter {
        case .all:
            return categories.map { ShortcutGroup(category: $0.id, shortcuts: $0.shortcuts) }
        case .category(let category):
            let items = categories.first(where: { $0.id == category })?.shortcuts ?? []
            return [ShortcutGroup(category: category, shortcuts: items)]
        case .favorites:
            return []
        }
    }

    var showSectionHeaders: Bool {
        isSearching || filter == .all
    }

    var headerTitle: String {
        isSearching ? "搜索结果" : filter.title
    }

    var headerSubtitle: String {
        let count = displayedShortcuts.count
        if isSearching {
            return count == 0 ? "没有匹配的快捷键" : "找到 \(count) 个相关快捷键"
        }
        switch filter {
        case .all:
            return "\(count) 个常用快捷键，按功能分类整理"
        case .favorites:
            return count == 0 ? "把常用快捷键收进来，随时速查" : "\(count) 个常用收藏，集中放在这里"
        case .category:
            return "\(count) 个快捷键 · 已掌握 \(scopeDone) 个"
        }
    }

    var progressTitle: String {
        if isSearching { return "搜索结果" }
        switch filter {
        case .all: return "全部进度"
        case .favorites: return "收藏进度"
        case .category: return "本分类进度"
        }
    }

    var scopeDone: Int {
        doneCount(in: displayedShortcuts)
    }

    var scopeTotal: Int {
        displayedShortcuts.count
    }

    var scopeProgress: Double {
        guard scopeTotal > 0 else { return 0 }
        return Double(scopeDone) / Double(scopeTotal)
    }

    var shouldShowProgressCard: Bool {
        !isSearching && !displayedShortcuts.isEmpty
    }

    func doneCount(in shortcuts: [Shortcut]) -> Int {
        shortcuts.reduce(0) { $0 + (learnedIDs.contains($1.id) ? 1 : 0) }
    }

    func isLearned(_ id: String) -> Bool {
        learnedIDs.contains(id)
    }

    func isFavorite(_ id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    var hoveredShortcut: Shortcut? {
        guard let hoveredShortcutID else { return nil }
        return shortcutsByID[hoveredShortcutID]
    }

    func shortcut(withID id: String) -> Shortcut? {
        shortcutsByID[id]
    }

    func setHovered(_ id: String) {
        guard shortcutsByID[id] != nil, hoveredShortcutID != id else { return }
        hoveredShortcutID = id
    }

    func clearHover(if id: String) {
        if hoveredShortcutID == id {
            hoveredShortcutID = nil
        }
    }

    func clearHover() {
        if hoveredShortcutID != nil {
            hoveredShortcutID = nil
        }
    }

    func toggleLearned(_ id: String) {
        if learnedIDs.contains(id) {
            learnedIDs.remove(id)
        } else {
            learnedIDs.insert(id)
        }
        saveLearned()
        validateHover()
    }

    func toggleFavorite(_ id: String) {
        if favoriteIDs.contains(id) {
            favoriteIDs.remove(id)
        } else {
            favoriteIDs.insert(id)
        }
        saveFavorites()
        validateHover()
    }

    func selectFilter(_ newFilter: SidebarFilter) {
        if filter != newFilter {
            filter = newFilter
        }
        if !searchText.isEmpty {
            searchText = ""
        }
    }

    @discardableResult
    func selectHotKey(id: String) -> Bool {
        guard let preset = HotKeyManager.preset(id: id) else { return false }
        guard HotKeyManager.shared.applyPreset(preset) else { return false }
        selectedHotKeyID = preset.id
        UserDefaults.standard.set(preset.id, forKey: Keys.hotKey)
        return true
    }

    func clearSearch() {
        searchText = ""
        requestSearchFocus()
    }

    func requestSearchFocus() {
        searchFocusTick &+= 1
    }

    func requestRandom() {
        randomTick &+= 1
    }

    func prepareForPresentation() {
        clearHover()
        if !searchText.isEmpty {
            searchText = ""
        }
        requestSearchFocus()
    }

    func resetProgress() {
        learnedIDs.removeAll()
        saveLearned()
    }

    private func saveLearned() {
        UserDefaults.standard.set(Array(learnedIDs).sorted(), forKey: Keys.learned)
    }

    private func saveFavorites() {
        UserDefaults.standard.set(Array(favoriteIDs).sorted(), forKey: Keys.favorites)
    }

    private func validateHover() {
        guard let id = hoveredShortcutID else { return }
        if !displayedShortcuts.contains(where: { $0.id == id }) {
            hoveredShortcutID = nil
        }
    }

    private func matches(_ shortcut: Shortcut, query: String) -> Bool {
        var normalized = query.lowercased()
            .replacingOccurrences(of: "+", with: " ")
            .replacingOccurrences(of: "-", with: " ")
        for glyph in ["⌘", "⌥", "⌃", "⇧"] {
            normalized = normalized.replacingOccurrences(of: glyph, with: " \(glyph) ")
        }

        let rawTokens = normalized.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !rawTokens.isEmpty else { return true }

        let aliases: [String: String] = [
            "command": "⌘", "cmd": "⌘",
            "option": "⌥", "opt": "⌥", "alt": "⌥",
            "control": "⌃", "ctrl": "⌃",
            "shift": "⇧",
            "fn": "Fn", "function": "Fn"
        ]
        let tokens = rawTokens.map { aliases[$0] ?? $0 }

        let modifierTokens: Set<String> = ["⌘", "⌥", "⌃", "⇧", "Fn"]
        let hasModifier = tokens.contains { modifierTokens.contains($0) }

        if hasModifier, tokens.allSatisfy({ isKeyLike($0) }) {
            let tokenSet = Set(tokens.map { canonicalKey($0) })
            let keySet = Set(shortcut.keys.map { canonicalKey($0.lowercased()) })
            if tokenSet.allSatisfy({ modifierTokens.contains($0) }) {
                return tokenSet.isSubset(of: keySet)
            }
            return tokenSet == keySet
        }

        let haystack = shortcut.searchText
            + " " + shortcut.category.name.lowercased()
            + " " + shortcut.category.railName.lowercased()
            + " " + shortcut.category.rawValue
        return tokens.allSatisfy { haystack.contains($0) }
    }

    private func canonicalKey(_ token: String) -> String {
        switch token {
        case "↩", "enter", "return":
            return "↩"
        case "⌫", "delete", "backspace":
            return "⌫"
        case "esc", "escape", "⎋":
            return "esc"
        case "fn", "function":
            return "Fn"
        default:
            return token
        }
    }

    private func isKeyLike(_ token: String) -> Bool {
        let modifiers: Set<String> = ["⌘", "⌥", "⌃", "⇧", "Fn"]
        if modifiers.contains(token) { return true }

        let namedKeys: Set<String> = [
            "space", "tab", "esc", "escape", "return", "enter", "delete", "backspace",
            "1…9", "←", "→", "↑", "↓", "↩", "⌫", "⎋", "fn", "function",
            "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9", "f10", "f11", "f12"
        ]
        if namedKeys.contains(token) { return true }

        if token.count == 1, let scalar = token.unicodeScalars.first, scalar.isASCII {
            return true
        }
        return false
    }
}
