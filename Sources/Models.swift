import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

enum CategoryID: String, CaseIterable, Identifiable {
    case basics
    case finder
    case windows
    case text
    case browser
    case capture
    case system

    var id: String { rawValue }

    var name: String {
        switch self {
        case .basics: return "入门基础"
        case .finder: return "访达 Finder"
        case .windows: return "窗口与多任务"
        case .text: return "文本编辑"
        case .browser: return "浏览器"
        case .capture: return "截图与录屏"
        case .system: return "系统与效率"
        }
    }

    var railName: String {
        switch self {
        case .basics: return "入门"
        case .finder: return "访达"
        case .windows: return "窗口"
        case .text: return "文本"
        case .browser: return "浏览器"
        case .capture: return "截图"
        case .system: return "系统"
        }
    }

    var icon: String {
        switch self {
        case .basics: return "sparkles"
        case .finder: return "face.smiling"
        case .windows: return "macwindow.on.rectangle"
        case .text: return "text.cursor"
        case .browser: return "safari"
        case .capture: return "camera.viewfinder"
        case .system: return "gearshape.fill"
        }
    }

    var tintHex: UInt32 {
        switch self {
        case .basics: return 0x6EA8FF
        case .finder: return 0x5FD4E8
        case .windows: return 0xA78BFA
        case .text: return 0x5EEAD4
        case .browser: return 0xFDBA74
        case .capture: return 0xFB7185
        case .system: return 0xFFC857
        }
    }

    var tint: Color { Color(hex: tintHex) }
}

struct ShortcutSpec {
    let id: String
    let title: String
    let detail: String
    let keys: [String]
    var keywords: [String] = []
}

struct Shortcut: Identifiable {
    let id: String
    let title: String
    let detail: String
    let keys: [String]
    let category: CategoryID
    let searchText: String

    private static let modifierAliases: [String: String] = [
        "⌘": "command cmd",
        "⌥": "option opt alt",
        "⌃": "control ctrl",
        "⇧": "shift"
    ]

    init(id: String, title: String, detail: String, keys: [String], keywords: [String] = [], category: CategoryID) {
        self.id = id
        self.title = title
        self.detail = detail
        self.keys = keys
        self.category = category

        let aliasText = keys.compactMap { Self.modifierAliases[$0] }.joined(separator: " ")
        let joinedKeys = keys.joined(separator: " ")
        self.searchText = [
            title.lowercased(),
            detail.lowercased(),
            joinedKeys.lowercased(),
            keys.joined().lowercased(),
            aliasText,
            keywords.joined(separator: " ").lowercased()
        ].joined(separator: " ")
    }
}

struct ShortcutCategory: Identifiable {
    let id: CategoryID
    let shortcuts: [Shortcut]

    init(id: CategoryID, _ specs: [ShortcutSpec]) {
        self.id = id
        self.shortcuts = specs.map {
            Shortcut(id: $0.id, title: $0.title, detail: $0.detail, keys: $0.keys, keywords: $0.keywords, category: id)
        }
    }
}

struct ShortcutGroup: Identifiable {
    let category: CategoryID
    let shortcuts: [Shortcut]
    var id: String { category.id }
}

enum ShortcutCatalog {
    static let categories: [ShortcutCategory] = [
        ShortcutCategory(id: .basics, [
            .init(id: "basics.copy", title: "复制", detail: "把选中的内容复制到剪贴板", keys: ["⌘", "C"], keywords: ["copy", "command c", "cmd c"]),
            .init(id: "basics.paste", title: "粘贴", detail: "把剪贴板的内容放到当前位置", keys: ["⌘", "V"], keywords: ["paste", "command v"]),
            .init(id: "basics.cut", title: "剪切", detail: "移除选中内容并放入剪贴板", keys: ["⌘", "X"], keywords: ["cut", "command x"]),
            .init(id: "basics.undo", title: "撤销", detail: "撤回刚刚完成的上一步操作", keys: ["⌘", "Z"], keywords: ["undo"]),
            .init(id: "basics.redo", title: "重做", detail: "恢复刚刚撤销的操作", keys: ["⇧", "⌘", "Z"], keywords: ["redo"]),
            .init(id: "basics.selectAll", title: "全选", detail: "选中当前内容或全部项目", keys: ["⌘", "A"], keywords: ["select all"]),
            .init(id: "basics.save", title: "保存", detail: "保存当前正在编辑的文档", keys: ["⌘", "S"], keywords: ["save"]),
            .init(id: "basics.find", title: "查找", detail: "在当前页面或文档中搜索文字", keys: ["⌘", "F"], keywords: ["find", "search"]),
            .init(id: "basics.spotlight", title: "聚焦搜索", detail: "搜索应用、文件和网页内容", keys: ["⌘", "Space"], keywords: ["spotlight", "search"])
        ]),
        ShortcutCategory(id: .finder, [
            .init(id: "finder.open", title: "打开访达窗口", detail: "随时打开一个新的访达窗口", keys: ["⌥", "⌘", "Space"], keywords: ["finder", "open"]),
            .init(id: "finder.newWindow", title: "新建访达窗口", detail: "再开一个窗口，方便整理文件", keys: ["⌘", "N"], keywords: ["new window"]),
            .init(id: "finder.newFolder", title: "新建文件夹", detail: "为选中的项目创建文件夹", keys: ["⇧", "⌘", "N"], keywords: ["new folder"]),
            .init(id: "finder.goToFolder", title: "前往文件夹", detail: "输入路径，直达指定目录", keys: ["⇧", "⌘", "G"], keywords: ["go to folder", "path"]),
            .init(id: "finder.getInfo", title: "显示简介", detail: "查看文件的大小、类型和路径", keys: ["⌘", "I"], keywords: ["get info"]),
            .init(id: "finder.rename", title: "重命名", detail: "为选中的文件或文件夹改名", keys: ["↩"], keywords: ["rename", "return", "enter"]),
            .init(id: "finder.trash", title: "移到废纸篓", detail: "把选中的项目移到废纸篓", keys: ["⌘", "⌫"], keywords: ["trash", "delete"]),
            .init(id: "finder.quickLook", title: "快速查看", detail: "不用打开应用，预览文件内容", keys: ["Space"], keywords: ["quick look"]),
            .init(id: "finder.hiddenFiles", title: "显示隐藏文件", detail: "切换显示以点开头的隐藏文件", keys: ["⇧", "⌘", "."], keywords: ["hidden files"]),
            .init(id: "finder.copyPath", title: "拷贝文件路径", detail: "复制所选项目的完整路径", keys: ["⌥", "⌘", "C"], keywords: ["copy path"]),
            .init(id: "finder.duplicate", title: "复制所选项目", detail: "在原位置快速创建一份副本", keys: ["⌘", "D"], keywords: ["duplicate"])
        ]),
        ShortcutCategory(id: .windows, [
            .init(id: "windows.missionControl", title: "调度中心", detail: "纵览所有已打开的窗口", keys: ["⌃", "↑"], keywords: ["mission control"]),
            .init(id: "windows.appWindows", title: "当前应用的窗口", detail: "展开当前应用的全部窗口", keys: ["⌃", "↓"], keywords: ["application windows"]),
            .init(id: "windows.switchApp", title: "切换应用", detail: "在最近使用的应用之间切换", keys: ["⌘", "Tab"], keywords: ["switch app", "cmd tab"]),
            .init(id: "windows.switchWindow", title: "同应用切换窗口", detail: "在同一应用的多个窗口间切换", keys: ["⌘", "`"], keywords: ["switch window"]),
            .init(id: "windows.minimize", title: "最小化", detail: "把当前窗口收进程序坞", keys: ["⌘", "M"], keywords: ["minimize"]),
            .init(id: "windows.hideApp", title: "隐藏当前应用", detail: "隐藏当前应用的全部窗口", keys: ["⌘", "H"], keywords: ["hide"]),
            .init(id: "windows.close", title: "关闭窗口", detail: "关闭当前窗口，但不退出应用", keys: ["⌘", "W"], keywords: ["close window"]),
            .init(id: "windows.quit", title: "退出应用", detail: "完全退出当前正在使用的应用", keys: ["⌘", "Q"], keywords: ["quit"]),
            .init(id: "windows.fullScreen", title: "进入全屏", detail: "让当前窗口铺满整个屏幕", keys: ["⌃", "⌘", "F"], keywords: ["full screen"])
        ]),
        ShortcutCategory(id: .text, [
            .init(id: "text.lineStart", title: "移到行首", detail: "光标跳到当前行的开头", keys: ["⌘", "←"], keywords: ["line start"]),
            .init(id: "text.lineEnd", title: "移到行尾", detail: "光标跳到当前行的末尾", keys: ["⌘", "→"], keywords: ["line end"]),
            .init(id: "text.docStart", title: "移到文稿开头", detail: "跳到整篇内容的顶部", keys: ["⌘", "↑"], keywords: ["document start"]),
            .init(id: "text.docEnd", title: "移到文稿结尾", detail: "跳到整篇内容的底部", keys: ["⌘", "↓"], keywords: ["document end"]),
            .init(id: "text.wordLeft", title: "按词左移", detail: "一次向左跳过一整个单词", keys: ["⌥", "←"], keywords: ["word left"]),
            .init(id: "text.wordRight", title: "按词右移", detail: "一次向右跳过一整个单词", keys: ["⌥", "→"], keywords: ["word right"]),
            .init(id: "text.deleteLine", title: "删除到行首", detail: "删掉光标到行首的全部内容", keys: ["⌘", "⌫"], keywords: ["delete to line start"]),
            .init(id: "text.deleteWord", title: "按词删除", detail: "向前删除一整个单词", keys: ["⌥", "⌫"], keywords: ["delete word"]),
            .init(id: "text.emoji", title: "表情与符号", detail: "打开表情符号选择器", keys: ["⌃", "⌘", "Space"], keywords: ["emoji", "symbols"])
        ]),
        ShortcutCategory(id: .browser, [
            .init(id: "browser.newTab", title: "新建标签页", detail: "在当前浏览器中打开新标签", keys: ["⌘", "T"], keywords: ["new tab"]),
            .init(id: "browser.reopenTab", title: "恢复关闭的标签页", detail: "找回刚刚不小心关掉的页面", keys: ["⇧", "⌘", "T"], keywords: ["reopen tab"]),
            .init(id: "browser.addressBar", title: "聚焦地址栏", detail: "直接输入网址或搜索内容", keys: ["⌘", "L"], keywords: ["address bar", "url"]),
            .init(id: "browser.refresh", title: "重新载入页面", detail: "刷新当前正在浏览的网页", keys: ["⌘", "R"], keywords: ["refresh", "reload"]),
            .init(id: "browser.hardRefresh", title: "忽略缓存刷新", detail: "强制重新加载网页资源", keys: ["⇧", "⌘", "R"], keywords: ["hard refresh"]),
            .init(id: "browser.nextTab", title: "下一个标签页", detail: "切换到右侧的标签页", keys: ["⌃", "Tab"], keywords: ["next tab"]),
            .init(id: "browser.prevTab", title: "上一个标签页", detail: "切换到左侧的标签页", keys: ["⌃", "⇧", "Tab"], keywords: ["previous tab"]),
            .init(id: "browser.jumpTab", title: "跳到指定标签页", detail: "按顺序切换到第 1–9 个标签", keys: ["⌘", "1…9"], keywords: ["tab number"]),
            .init(id: "browser.closeTab", title: "关闭标签页", detail: "关闭当前标签页，不退出浏览器", keys: ["⌘", "W"], keywords: ["close tab"]),
            .init(id: "browser.bookmark", title: "添加书签", detail: "把当前网页加入书签栏", keys: ["⌘", "D"], keywords: ["bookmark"])
        ]),
        ShortcutCategory(id: .capture, [
            .init(id: "capture.full", title: "全屏截图", detail: "截取整个屏幕并保存到桌面", keys: ["⇧", "⌘", "3"], keywords: ["screenshot full"]),
            .init(id: "capture.area", title: "区域截图", detail: "拖选屏幕上的任意区域截图", keys: ["⇧", "⌘", "4"], keywords: ["screenshot area"]),
            .init(id: "capture.window", title: "窗口截图", detail: "先按 ⇧⌘4，再按空格并点按窗口", keys: ["⇧", "⌘", "4"], keywords: ["screenshot window"]),
            .init(id: "capture.toolbar", title: "截图与录屏工具栏", detail: "选择截图、录屏与保存位置", keys: ["⇧", "⌘", "5"], keywords: ["screenshot toolbar"]),
            .init(id: "capture.record", title: "录制屏幕", detail: "在工具栏中选择录制整个屏幕或所选区域", keys: ["⇧", "⌘", "5"], keywords: ["record screen"]),
            .init(id: "capture.clipboard", title: "区域截图到剪贴板", detail: "截图后直接复制，不保存到桌面", keys: ["⌃", "⇧", "⌘", "4"], keywords: ["screenshot clipboard"])
        ]),
        ShortcutCategory(id: .system, [
            .init(id: "system.lock", title: "锁定屏幕", detail: "离开座位时快速锁屏", keys: ["⌃", "⌘", "Q"], keywords: ["lock screen"]),
            .init(id: "system.forceQuit", title: "强制退出", detail: "应用无响应时打开强制退出窗口", keys: ["⌥", "⌘", "Esc"], keywords: ["force quit"]),
            .init(id: "system.input", title: "切换输入法", detail: "在已添加的输入法之间切换", keys: ["⌃", "Space"], keywords: ["input method"]),
            .init(id: "system.launchpad", title: "打开启动台", detail: "查看并打开所有已安装的应用", keys: ["F4"], keywords: ["launchpad"]),
            .init(id: "system.dock", title: "显示或隐藏程序坞", detail: "需要更大工作区时暂时隐藏程序坞", keys: ["⌥", "⌘", "D"], keywords: ["dock"]),
            .init(id: "system.brightnessDown", title: "降低屏幕亮度", detail: "把屏幕亮度调低一格", keys: ["F1"], keywords: ["brightness down"]),
            .init(id: "system.brightnessUp", title: "提高屏幕亮度", detail: "把屏幕亮度调高一格", keys: ["F2"], keywords: ["brightness up"]),
            .init(id: "system.mute", title: "静音", detail: "一键关闭 Mac 的声音", keys: ["F10"], keywords: ["mute"]),
            .init(id: "system.volumeDown", title: "降低音量", detail: "把音量调低一格", keys: ["F11"], keywords: ["volume down"]),
            .init(id: "system.volumeUp", title: "提高音量", detail: "把音量调高一格", keys: ["F12"], keywords: ["volume up"])
        ])
    ]
}
