import AppKit

@main
enum KeydeckMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = AppStore()
    private var panelController: PanelController!
    private var statusItem: NSStatusItem!
    private var statusMenu: NSMenu!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        panelController = PanelController(store: store)

        HotKeyManager.shared.start(preset: store.currentHotKey) { [weak self] in
            self?.panelController.toggle()
        }

        setupStatusItem()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.panelController.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panelController.show()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let image = NSImage(systemSymbolName: "command.square.fill", accessibilityDescription: "Keydeck")?
                .withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageLeading
            button.title = " Keydeck"
            button.font = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
            button.toolTip = "Keydeck · 点击打开快捷键侧边栏 · 快捷键 \(store.currentHotKey.title)"
        }

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusMenu = menu
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let hotkey = store.currentHotKey
        statusItem.button?.toolTip = "Keydeck · 点击打开快捷键侧边栏 · 快捷键 \(hotkey.title)"

        let openItem = NSMenuItem(title: "打开快捷键侧边栏（\(hotkey.title)）", action: #selector(openPanel), keyEquivalent: "")
        openItem.image = menuSymbol("sidebar.right")
        openItem.target = self
        menu.addItem(openItem)

        let hintItem = NSMenuItem(
            title: "当前快捷键  \(hotkey.title)  ·  \(hotkey.readable)",
            action: nil,
            keyEquivalent: ""
        )
        hintItem.isEnabled = false
        menu.addItem(hintItem)

        menu.addItem(.separator())

        let randomItem = NSMenuItem(title: "随机学一条", action: #selector(randomShortcut), keyEquivalent: "")
        randomItem.image = menuSymbol("shuffle")
        randomItem.target = self
        menu.addItem(randomItem)

        let learned = store.learnedIDs.count
        let total = store.allShortcuts.count

        let progressItem = NSMenuItem(title: "已掌握 \(learned) / \(total) 个快捷键", action: nil, keyEquivalent: "")
        progressItem.image = menuSymbol("checkmark.circle")
        progressItem.isEnabled = false
        menu.addItem(progressItem)

        let favoriteItem = NSMenuItem(title: "已收藏 \(store.favoriteIDs.count) 个快捷键", action: nil, keyEquivalent: "")
        favoriteItem.image = menuSymbol("star")
        favoriteItem.isEnabled = false
        menu.addItem(favoriteItem)

        menu.addItem(.separator())

        let hotkeyRoot = NSMenuItem(title: "呼出快捷键", action: nil, keyEquivalent: "")
        hotkeyRoot.image = menuSymbol("keyboard")
        let hotkeyMenu = NSMenu(title: "呼出快捷键")
        hotkeyMenu.autoenablesItems = false
        for preset in HotKeyManager.presets {
            let item = NSMenuItem(
                title: "\(preset.title)   \(preset.readable)",
                action: #selector(selectHotKey(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = preset.id
            item.state = preset.id == store.selectedHotKeyID ? .on : .off
            hotkeyMenu.addItem(item)
        }
        hotkeyRoot.submenu = hotkeyMenu
        menu.addItem(hotkeyRoot)

        let progressRoot = NSMenuItem(title: "学习进度", action: nil, keyEquivalent: "")
        progressRoot.image = menuSymbol("chart.bar")
        let progressMenu = NSMenu(title: "学习进度")
        progressMenu.autoenablesItems = false
        let resetItem = NSMenuItem(title: "重置学习进度…", action: #selector(resetProgress), keyEquivalent: "")
        resetItem.target = self
        resetItem.isEnabled = learned > 0
        progressMenu.addItem(resetItem)
        progressRoot.submenu = progressMenu
        menu.addItem(progressRoot)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 Keydeck", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func menuSymbol(_ name: String) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    }

    @objc private func openPanel() {
        DispatchQueue.main.async { [weak self] in
            self?.panelController.show()
        }
    }

    @objc private func randomShortcut() {
        store.selectFilter(.all)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.panelController.show()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { [weak self] in
                self?.store.requestRandom()
            }
        }
    }

    @objc private func selectHotKey(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        if !store.selectHotKey(id: id) {
            NSSound.beep()
            let alert = NSAlert()
            alert.messageText = "无法注册这个快捷键"
            alert.informativeText = "该组合可能已被其他应用占用，请选择另一个组合。"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "好")
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    @objc private func resetProgress() {
        let alert = NSAlert()
        alert.messageText = "重置学习进度？"
        alert.informativeText = "所有已掌握的标记都会被清除，收藏夹不会受到影响。此操作无法撤销。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "重置")
        alert.addButton(withTitle: "取消")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            store.resetProgress()
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
