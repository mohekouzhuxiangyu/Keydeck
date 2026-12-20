import Foundation
import Carbon.HIToolbox

func fireRegisteredHotKey() {
    var event: EventRef?
    let status = CreateEvent(nil, UInt32(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
    guard status == noErr, let event else { return }
    var hotKeyID = EventHotKeyID(signature: OSType(0x4B455944), id: 1)
    SetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        MemoryLayout<EventHotKeyID>.size,
        &hotKeyID
    )
    SendEventToEventTarget(event, GetApplicationEventTarget())
    ReleaseEvent(event)
}

func expect(_ condition: Bool, _ message: String) {
    if !condition {
        fputs("✗ \(message)\n", stderr)
        exit(1)
    }
}

func expectEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String) {
    if actual != expected {
        fputs("✗ \(message)\n  actual:   \(actual)\n  expected: \(expected)\n", stderr)
        exit(1)
    }
}

@main
struct StoreTests {
    static func main() {
        let defaults = UserDefaults.standard
        let testKeys = ["keydeck.learned", "keydeck.favorites", "keydeck.pinned", "keydeck.hotkey"]
        for key in testKeys {
            defaults.removeObject(forKey: key)
        }

        let store = AppStore()
        expect(store.isPinned, "fresh install starts with the sidebar pinned")

        // Catalog integrity
        expectEqual(store.allShortcuts.count, 64, "total shortcut count")
        expectEqual(Set(store.allShortcuts.map(\.id)).count, 64, "shortcut ids are unique")
        expectEqual(store.categories.count, 7, "category count")
        expectEqual(store.categories.map { $0.shortcuts.count }, [9, 11, 9, 9, 10, 6, 10], "shortcuts per category")
        for shortcut in store.allShortcuts {
            expect(!shortcut.title.isEmpty && !shortcut.detail.isEmpty, "shortcut copy is complete: \(shortcut.id)")
            expect(!shortcut.keys.isEmpty, "shortcut has keys: \(shortcut.id)")
            expect(shortcut.keys.count <= 4, "shortcut key row fits the card: \(shortcut.id)")
        }
        expectEqual(store.displayedGroups.count, 7, "all view groups")
        expect(store.showSectionHeaders, "all view shows section headers")

        func searchIDs(_ query: String) -> Set<String> {
            store.searchText = query
            return Set(store.displayedShortcuts.map(\.id))
        }

        // Chinese keyword search
        expectEqual(searchIDs("截图"), Set(["capture.full", "capture.area", "capture.window", "capture.toolbar", "capture.record", "capture.clipboard"]), "search 截图")
        expectEqual(searchIDs("截图 剪贴板"), Set(["capture.clipboard"]), "search multiple keywords")
        expectEqual(searchIDs("聚焦"), Set(["basics.spotlight", "finder.open"]), "search by title")
        expectEqual(searchIDs("访达").count, 11, "search by category")
        expect(searchIDs("不存在的快捷键").isEmpty, "search with no matches is empty")

        // Key-combination search
        expectEqual(searchIDs("command c"), Set(["basics.copy"]), "command c")
        expectEqual(searchIDs("cmd+c"), Set(["basics.copy"]), "cmd+c")
        expectEqual(searchIDs("cmd-c"), Set(["basics.copy"]), "cmd-c")
        expectEqual(searchIDs("⌘C"), Set(["basics.copy"]), "⌘C")
        expectEqual(searchIDs("option command d"), Set(["system.dock"]), "option command d")
        expectEqual(searchIDs("shift command z"), Set(["basics.redo"]), "shift command z")
        expectEqual(searchIDs("⇧⌘4"), Set(["capture.area", "capture.window"]), "⇧⌘4")
        expectEqual(searchIDs("shift command 4"), Set(["capture.area", "capture.window"]), "shift command 4")
        expectEqual(searchIDs("control shift command 4"), Set(["capture.clipboard"]), "control shift command 4")
        expectEqual(searchIDs("option command space"), Set(["finder.open"]), "option command space")
        expectEqual(searchIDs("command q"), Set(["windows.quit"]), "command q")
        expectEqual(searchIDs("command space"), Set(["basics.spotlight"]), "command space")
        expectEqual(searchIDs("control command space"), Set(["text.emoji"]), "control command space")
        expectEqual(searchIDs("return"), Set(["finder.rename"]), "return key alias")
        expectEqual(searchIDs("shift command r"), Set(["browser.reader"]), "shift command r")
        expectEqual(searchIDs("shift command d"), Set(["browser.readingList"]), "shift command d")
        expectEqual(searchIDs("fn shift a"), Set(["system.appsLauncher"]), "fn shift a")
        expectEqual(searchIDs("fn delete"), Set(["text.forwardDelete"]), "fn delete")
        expect(searchIDs("f4").isEmpty, "F4 is no longer listed as launchpad")
        expect(searchIDs("command").count > 40, "modifier-only search returns shortcuts using it")

        // Virtual keyboard mapping
        let virtualKeyIDs = KeyboardLayout.allKeyIDs
        expectEqual(KeyboardLayout.rows.count, 6, "virtual keyboard has six rows")
        expectEqual(virtualKeyIDs.count, KeyboardLayout.rows.flatMap { $0 }.count, "virtual keyboard key ids are unique")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["⌘", "C"]), Set(["cmdL", "cmdR", "C"]), "copy key mapping")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["⇧", "⌘", "Z"]), Set(["shiftL", "shiftR", "cmdL", "cmdR", "Z"]), "redo key mapping")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["⌥", "⌘", "Esc"]), Set(["optL", "optR", "cmdL", "cmdR", "esc"]), "force quit key mapping")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["⌃", "⌘", "F"]), Set(["ctrlL", "cmdL", "cmdR", "F"]), "fullscreen key mapping")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["Fn", "⌫"]), Set(["fn", "delete"]), "forward delete key mapping")
        expectEqual(KeyboardLayout.highlightedKeyIDs(for: ["Fn", "⇧", "A"]), Set(["fn", "shiftL", "shiftR", "A"]), "app launcher key mapping")
        let digitMapping = KeyboardLayout.highlightedKeyIDs(for: ["⌘", "1…9"])
        expect(digitMapping.isSuperset(of: Set(["cmdL", "cmdR", "1", "5", "9"])), "tab range lights modifier and digits")
        expectEqual(digitMapping.count, 11, "tab range lights digits 1 through 9 only")
        for shortcut in store.allShortcuts {
            let mapped = KeyboardLayout.highlightedKeyIDs(for: shortcut.keys)
            expect(!mapped.isEmpty, "shortcut highlights at least one virtual key: \(shortcut.id)")
            expect(mapped.isSubset(of: virtualKeyIDs), "virtual keyboard contains all keys for \(shortcut.id): \(mapped.subtracting(virtualKeyIDs))")
        }

        // Left/right modifier distinction
        let copyRoles = KeyboardLayout.highlightedKeys(for: ["⌘", "C"])
        expectEqual(copyRoles["cmdL"], .primary, "left command is the primary copy key")
        expectEqual(copyRoles["cmdR"], .alternate, "right command is the alternate copy key")
        expectEqual(copyRoles["C"], .primary, "letter key is primary")

        let redoRoles = KeyboardLayout.highlightedKeys(for: ["⇧", "⌘", "Z"])
        expectEqual(redoRoles["shiftL"], .primary, "left shift is primary for redo")
        expectEqual(redoRoles["shiftR"], .alternate, "right shift is alternate for redo")
        expectEqual(redoRoles["cmdL"], .primary, "left command is primary for redo")
        expectEqual(redoRoles["cmdR"], .alternate, "right command is alternate for redo")

        let forceQuitRoles = KeyboardLayout.highlightedKeys(for: ["⌥", "⌘", "Esc"])
        expectEqual(forceQuitRoles["optL"], .primary, "left option is primary for force quit")
        expectEqual(forceQuitRoles["optR"], .alternate, "right option is alternate for force quit")
        expectEqual(forceQuitRoles["cmdL"], .primary, "left command is primary for force quit")
        expectEqual(forceQuitRoles["cmdR"], .alternate, "right command is alternate for force quit")
        expectEqual(forceQuitRoles["esc"], .primary, "esc is primary")

        let alternateIDs: Set<String> = ["cmdR", "optR", "shiftR"]
        let leftPairs = ["cmdR": "cmdL", "optR": "optL", "shiftR": "shiftL"]
        for shortcut in store.allShortcuts {
            let roles = KeyboardLayout.highlightedKeys(for: shortcut.keys)
            expect(roles.values.contains(.primary), "shortcut has at least one primary key: \(shortcut.id)")
            expect(roles["ctrlR"] == nil, "no phantom right control key: \(shortcut.id)")
            for (keyID, role) in roles where role == .alternate {
                expect(alternateIDs.contains(keyID), "only mirrored modifier keys are alternate: \(shortcut.id) -> \(keyID)")
                expectEqual(roles[leftPairs[keyID] ?? ""], .primary, "alternate key \(keyID) has a primary counterpart for \(shortcut.id)")
            }
        }

        // Hover state for the keyboard guide
        expect(store.hoveredShortcut == nil, "no hover initially")
        store.setHovered("basics.copy")
        expectEqual(store.hoveredShortcutID, "basics.copy", "hover sets shortcut")
        expectEqual(store.hoveredShortcut?.keys, ["⌘", "C"], "hover resolves shortcut")
        store.clearHover(if: "basics.spotlight")
        expectEqual(store.hoveredShortcutID, "basics.copy", "clearing another shortcut keeps hover")
        store.clearHover(if: "basics.copy")
        expect(store.hoveredShortcutID == nil, "clearing matching shortcut removes hover")
        store.setHovered("does.not.exist")
        expect(store.hoveredShortcutID == nil, "unknown shortcut id is ignored")
        store.setHovered("basics.copy")
        store.searchText = "截图"
        expect(store.hoveredShortcutID == nil, "searching clears hover")

        // Filters
        store.selectFilter(.category(.capture))
        expectEqual(store.searchText, "", "selecting a filter clears search")
        expectEqual(store.displayedShortcuts.count, 6, "capture category count")
        expectEqual(store.scopeTotal, 6, "capture scope total")
        expect(!store.showSectionHeaders, "single category hides section headers")
        expectEqual(store.headerTitle, "截图与录屏", "category header title")

        store.setHovered("capture.area")
        store.searchText = "截图"
        expect(store.hoveredShortcutID == nil, "typing a query clears hover")
        expectEqual(store.displayedShortcuts.count, 6, "search spans all categories regardless of filter")

        store.selectFilter(.category(.windows))
        store.searchText = "截图"
        expectEqual(store.displayedShortcuts.count, 6, "search ignores selected category")
        store.clearSearch()
        expectEqual(store.searchText, "", "clearSearch empties query")
        expectEqual(store.displayedShortcuts.count, 9, "clearing search returns to category")
        expectEqual(store.headerTitle, "窗口与多任务", "category filter restored")
        store.setHovered("windows.quit")
        store.selectFilter(.category(.capture))
        expect(store.hoveredShortcutID == nil, "changing filter clears hover")

        // Progress and favorites
        store.selectFilter(.all)
        expectEqual(store.scopeDone, 0, "initial done count")
        store.toggleLearned("basics.copy")
        expect(store.isLearned("basics.copy"), "learned flag set")
        expectEqual(store.scopeDone, 1, "done count after toggle")
        expect(abs(store.scopeProgress - 1.0 / 64.0) < 0.0001, "overall progress fraction")

        store.selectFilter(.category(.capture))
        expectEqual(store.scopeDone, 0, "category-specific done count")
        store.toggleLearned("capture.area")
        expectEqual(store.scopeDone, 1, "category done count increments")
        expect(abs(store.scopeProgress - 1.0 / 6.0) < 0.0001, "category progress fraction")

        store.toggleFavorite("basics.copy")
        store.toggleFavorite("capture.area")
        store.selectFilter(.favorites)
        expectEqual(store.displayedShortcuts.map(\.id), ["basics.copy", "capture.area"], "favorites preserve catalog order")
        expectEqual(store.scopeDone, 2, "favorites progress counts learned favorites")
        expectEqual(store.progressTitle, "收藏进度", "favorites progress title")
        expect(!store.showSectionHeaders, "favorites view has no section headers")

        store.setHovered("basics.copy")
        store.toggleFavorite("basics.copy")
        expect(store.hoveredShortcutID == nil, "removing the hovered favorite clears hover")
        expectEqual(store.displayedShortcuts.map(\.id), ["capture.area"], "unfavoriting updates favorites view")

        // Persistence across launches
        store.toggleFavorite("basics.copy")
        let relaunched = AppStore()
        expect(relaunched.isLearned("basics.copy"), "learned IDs persist")
        expect(relaunched.isLearned("capture.area"), "learned IDs persist for category items")
        expect(relaunched.isFavorite("basics.copy"), "favorite IDs persist")
        expect(relaunched.isFavorite("capture.area"), "favorite IDs persist")
        expect(relaunched.favoriteIDs.count == 2, "favorite count persists")

        // Reset progress keeps favorites
        relaunched.resetProgress()
        expect(relaunched.learnedIDs.isEmpty, "reset clears learned IDs")
        expectEqual(relaunched.favoriteIDs.count, 2, "reset keeps favorites")

        // Pinned state
        relaunched.isPinned = true
        expect(AppStore().isPinned, "pinned state persists")
        relaunched.isPinned = false

        // Presentation reset
        let presentationStore = AppStore()
        presentationStore.setHovered("basics.copy")
        presentationStore.prepareForPresentation()
        expect(presentationStore.hoveredShortcutID == nil, "preparing the panel clears hover")

        // Global hotkey registration (Carbon)
        expectEqual(HotKeyManager.presets.count, 4, "hotkey preset count")
        expectEqual(Set(HotKeyManager.presets.map(\.id)).count, 4, "hotkey preset ids are unique")
        expect(HotKeyManager.shared.applyPreset(HotKeyManager.defaultPreset), "default global hotkey registers")
        expect(HotKeyManager.shared.applyPreset(HotKeyManager.presets[1]), "alternate global hotkey registers")
        expect(HotKeyManager.shared.applyPreset(HotKeyManager.defaultPreset), "default hotkey re-registers")
        expectEqual(HotKeyManager.preset(id: "missing"), nil, "unknown hotkey preset returns nil")

        var firedCount = 0
        HotKeyManager.shared.start(preset: HotKeyManager.defaultPreset) {
            firedCount += 1
        }
        fireRegisteredHotKey()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        expectEqual(firedCount, 1, "global hotkey callback fires")

        // Official Apple shortcut snapshot
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let snapshotURL = projectRoot.appendingPathComponent(OfficialData.snapshotRelativePath)
        do {
            let snapshot = try OfficialData.loadSnapshot(at: snapshotURL)
            expectEqual(snapshot.sources.count, 6, "official snapshot source count")
            for source in snapshot.sources {
                expect(!source.shortcuts.isEmpty, "official source has shortcuts: \(source.id)")
                expect(source.url.hasPrefix("https://support.apple.com/"), "official source uses Apple Support URL: \(source.id)")
            }
            let report = OfficialData.verify(categories: ShortcutCatalog.categories, snapshot: snapshot)
            expectEqual(report.shortcutCount, 64, "official verification covers every shortcut")
            expectEqual(report.verifiedCount, 64, "all shortcuts match official keys")
            expect(report.isValid, "catalog matches official snapshot: \(report.issues.map(\.description).joined(separator: "; "))")
        } catch {
            fputs("✗ Failed to load official snapshot: \(error)\n", stderr)
            exit(1)
        }

        for key in testKeys {
            defaults.removeObject(forKey: key)
        }

        print("✓ All store checks passed")
    }
}
