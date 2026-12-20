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
    let officialSource: String
}

struct Shortcut: Identifiable {
    let id: String
    let title: String
    let detail: String
    let keys: [String]
    let category: CategoryID
    let officialSource: String
    let searchText: String

    private static let modifierAliases: [String: String] = [
        "⌘": "command cmd",
        "⌥": "option opt alt",
        "⌃": "control ctrl",
        "⇧": "shift",
        "Fn": "fn function"
    ]

    init(id: String, title: String, detail: String, keys: [String], keywords: [String] = [], category: CategoryID, officialSource: String) {
        self.id = id
        self.title = title
        self.detail = detail
        self.keys = keys
        self.category = category
        self.officialSource = officialSource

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
            Shortcut(
                id: $0.id,
                title: $0.title,
                detail: $0.detail,
                keys: $0.keys,
                keywords: $0.keywords,
                category: id,
                officialSource: $0.officialSource
            )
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
            .init(id: "basics.copy", title: "拷贝", detail: "把选中的内容拷贝到剪贴板，文件同样适用", keys: ["⌘", "C"], keywords: ["复制", "copy", "command c", "cmd c"], officialSource: "102650"),
            .init(id: "basics.paste", title: "粘贴", detail: "把剪贴板的内容粘贴到当前文稿或 App", keys: ["⌘", "V"], keywords: ["paste", "command v"], officialSource: "102650"),
            .init(id: "basics.cut", title: "剪切", detail: "剪切所选项目并拷贝到剪贴板", keys: ["⌘", "X"], keywords: ["cut", "command x"], officialSource: "102650"),
            .init(id: "basics.undo", title: "撤销", detail: "撤销上一个命令", keys: ["⌘", "Z"], keywords: ["undo"], officialSource: "102650"),
            .init(id: "basics.redo", title: "重做", detail: "反向完成撤销，恢复刚刚撤销的操作", keys: ["⇧", "⌘", "Z"], keywords: ["redo"], officialSource: "102650"),
            .init(id: "basics.selectAll", title: "全选", detail: "选择所有项目", keys: ["⌘", "A"], keywords: ["select all"], officialSource: "102650"),
            .init(id: "basics.save", title: "保存", detail: "存储当前正在编辑的文稿", keys: ["⌘", "S"], keywords: ["save"], officialSource: "102650"),
            .init(id: "basics.find", title: "查找", detail: "查找文稿中的项目或打开“查找”窗口", keys: ["⌘", "F"], keywords: ["find", "search"], officialSource: "102650"),
            .init(id: "basics.spotlight", title: "聚焦搜索", detail: "显示或隐藏“聚焦”搜索栏", keys: ["⌘", "Space"], keywords: ["spotlight", "search"], officialSource: "102650")
        ]),
        ShortcutCategory(id: .finder, [
            .init(id: "finder.open", title: "访达聚焦搜索", detail: "在“访达”窗口中打开“聚焦”搜索，查找文件与文件夹", keys: ["⌥", "⌘", "Space"], keywords: ["finder", "spotlight", "open"], officialSource: "102650"),
            .init(id: "finder.newWindow", title: "新建访达窗口", detail: "打开一个新的“访达”窗口", keys: ["⌘", "N"], keywords: ["new window"], officialSource: "102650"),
            .init(id: "finder.newFolder", title: "新建文件夹", detail: "在“访达”中创建一个新的空文件夹", keys: ["⇧", "⌘", "N"], keywords: ["new folder"], officialSource: "102650"),
            .init(id: "finder.goToFolder", title: "前往文件夹", detail: "打开“前往文件夹”窗口，输入路径直达目录", keys: ["⇧", "⌘", "G"], keywords: ["go to folder", "path"], officialSource: "102650"),
            .init(id: "finder.getInfo", title: "显示简介", detail: "显示所选文件的“显示简介”窗口", keys: ["⌘", "I"], keywords: ["get info"], officialSource: "102650"),
            .init(id: "finder.rename", title: "重命名", detail: "选中项目后按下 Return，输入新名称再按一次 Return", keys: ["↩"], keywords: ["rename", "return", "enter"], officialSource: "mchlp1144"),
            .init(id: "finder.enclosingFolder", title: "打开上层文件夹", detail: "打开包含当前文件夹的文件夹", keys: ["⌘", "↑"], keywords: ["enclosing folder", "parent folder"], officialSource: "102650"),
            .init(id: "finder.trash", title: "移到废纸篓", detail: "将所选项目移到废纸篓", keys: ["⌘", "⌫"], keywords: ["trash", "delete"], officialSource: "102650"),
            .init(id: "finder.quickLook", title: "快速查看", detail: "使用“快速查看”预览所选项目，无需打开 App", keys: ["Space"], keywords: ["quick look"], officialSource: "102650"),
            .init(id: "finder.emptyTrash", title: "清倒废纸篓", detail: "清倒废纸篓，操作前会请求确认", keys: ["⇧", "⌘", "⌫"], keywords: ["empty trash"], officialSource: "102650"),
            .init(id: "finder.duplicate", title: "复制所选项目", detail: "为所选文件快速创建一份副本", keys: ["⌘", "D"], keywords: ["duplicate"], officialSource: "102650")
        ]),
        ShortcutCategory(id: .windows, [
            .init(id: "windows.missionControl", title: "调度中心", detail: "打开调度中心，总览所有已打开的窗口和空间", keys: ["⌃", "↑"], keywords: ["mission control"], officialSource: "102650"),
            .init(id: "windows.appWindows", title: "当前应用的窗口", detail: "显示最前方 App 的所有窗口", keys: ["⌃", "↓"], keywords: ["application windows"], officialSource: "102650"),
            .init(id: "windows.switchApp", title: "切换应用", detail: "在多个打开的 App 之间切换到下一个最近使用的 App", keys: ["⌘", "Tab"], keywords: ["switch app", "cmd tab"], officialSource: "102650"),
            .init(id: "windows.switchWindow", title: "同应用切换窗口", detail: "在当前 App 的各个窗口之间切换", keys: ["⌘", "`"], keywords: ["switch window"], officialSource: "102650"),
            .init(id: "windows.minimize", title: "最小化", detail: "将最前方的窗口最小化至程序坞", keys: ["⌘", "M"], keywords: ["minimize"], officialSource: "102650"),
            .init(id: "windows.hideApp", title: "隐藏当前应用", detail: "隐藏最前方 App 的窗口", keys: ["⌘", "H"], keywords: ["hide"], officialSource: "102650"),
            .init(id: "windows.close", title: "关闭窗口", detail: "关闭最前方的窗口", keys: ["⌘", "W"], keywords: ["close window", "close tab"], officialSource: "102650"),
            .init(id: "windows.quit", title: "退出应用", detail: "退出当前 App", keys: ["⌘", "Q"], keywords: ["quit"], officialSource: "102650"),
            .init(id: "windows.fullScreen", title: "进入全屏", detail: "以全屏模式使用 App 或停止全屏", keys: ["⌃", "⌘", "F"], keywords: ["full screen"], officialSource: "102650")
        ]),
        ShortcutCategory(id: .text, [
            .init(id: "text.lineStart", title: "移到行首", detail: "将插入点移至当前行的行首", keys: ["⌘", "←"], keywords: ["line start"], officialSource: "102650"),
            .init(id: "text.lineEnd", title: "移到行尾", detail: "将插入点移至当前行的行尾", keys: ["⌘", "→"], keywords: ["line end"], officialSource: "102650"),
            .init(id: "text.docStart", title: "移到文稿开头", detail: "将插入点移至文稿开头", keys: ["⌘", "↑"], keywords: ["document start"], officialSource: "102650"),
            .init(id: "text.docEnd", title: "移到文稿结尾", detail: "将插入点移至文稿末尾", keys: ["⌘", "↓"], keywords: ["document end"], officialSource: "102650"),
            .init(id: "text.wordLeft", title: "按词左移", detail: "将插入点移至上一字词的词首", keys: ["⌥", "←"], keywords: ["word left"], officialSource: "102650"),
            .init(id: "text.wordRight", title: "按词右移", detail: "将插入点移至下一字词的词尾", keys: ["⌥", "→"], keywords: ["word right"], officialSource: "102650"),
            .init(id: "text.forwardDelete", title: "向后删除", detail: "删除插入点右边的字符，也可使用 Control-D", keys: ["Fn", "⌫"], keywords: ["forward delete", "fn delete"], officialSource: "102650"),
            .init(id: "text.deleteWord", title: "按词删除", detail: "删除插入点左边的一整个字词", keys: ["⌥", "⌫"], keywords: ["delete word"], officialSource: "102650"),
            .init(id: "text.emoji", title: "表情与符号", detail: "打开字符检视器，选取表情符号和其他符号", keys: ["⌃", "⌘", "Space"], keywords: ["emoji", "symbols", "fn e"], officialSource: "102650")
        ]),
        ShortcutCategory(id: .browser, [
            .init(id: "browser.newTab", title: "新建标签页", detail: "打开新标签页", keys: ["⌘", "T"], keywords: ["new tab"], officialSource: "102650"),
            .init(id: "browser.reopenTab", title: "恢复关闭的标签页", detail: "重新打开上次关闭的标签页", keys: ["⇧", "⌘", "T"], keywords: ["reopen tab"], officialSource: "safari"),
            .init(id: "browser.addressBar", title: "选择智能搜索栏", detail: "选中地址栏，直接输入网址或搜索内容", keys: ["⌘", "L"], keywords: ["address bar", "url"], officialSource: "safari"),
            .init(id: "browser.refresh", title: "重新载入页面", detail: "刷新当前正在浏览的网页", keys: ["⌘", "R"], keywords: ["refresh", "reload"], officialSource: "102650"),
            .init(id: "browser.reader", title: "打开阅读器", detail: "在 Safari 中打开阅读器，专注阅读文章", keys: ["⇧", "⌘", "R"], keywords: ["reader", "safari reader"], officialSource: "safari"),
            .init(id: "browser.nextTab", title: "下一个标签页", detail: "前往下一个标签页", keys: ["⌃", "Tab"], keywords: ["next tab"], officialSource: "safari"),
            .init(id: "browser.prevTab", title: "上一个标签页", detail: "前往上一个标签页", keys: ["⌃", "⇧", "Tab"], keywords: ["previous tab"], officialSource: "safari"),
            .init(id: "browser.jumpTab", title: "跳到指定标签页", detail: "⌘1 到 ⌘8 选择对应标签页，⌘9 选择最后一个标签页", keys: ["⌘", "1…9"], keywords: ["tab number"], officialSource: "safari"),
            .init(id: "browser.closeTab", title: "关闭标签页", detail: "关闭活跃的标签页", keys: ["⌘", "W"], keywords: ["close tab"], officialSource: "safari"),
            .init(id: "browser.readingList", title: "添加到阅读列表", detail: "把当前网页添加到 Safari 阅读列表，稍后阅读", keys: ["⇧", "⌘", "D"], keywords: ["reading list"], officialSource: "safari")
        ]),
        ShortcutCategory(id: .capture, [
            .init(id: "capture.full", title: "全屏截图", detail: "截取整个屏幕并保存到桌面", keys: ["⇧", "⌘", "3"], keywords: ["screenshot full"], officialSource: "102646"),
            .init(id: "capture.area", title: "区域截图", detail: "拖选屏幕上的任意区域截图", keys: ["⇧", "⌘", "4"], keywords: ["screenshot area"], officialSource: "102646"),
            .init(id: "capture.window", title: "窗口截图", detail: "先按 ⇧⌘4，再按空格并点按窗口", keys: ["⇧", "⌘", "4"], keywords: ["screenshot window"], officialSource: "102646"),
            .init(id: "capture.toolbar", title: "截图与录屏工具栏", detail: "打开“截屏”App，选择截图、录屏与保存位置", keys: ["⇧", "⌘", "5"], keywords: ["screenshot toolbar"], officialSource: "102646"),
            .init(id: "capture.record", title: "录制屏幕", detail: "录制整个屏幕或所选部分，按 ⌃⌘Esc 停止录制", keys: ["⇧", "⌘", "5"], keywords: ["record screen", "screen recording"], officialSource: "102618"),
            .init(id: "capture.clipboard", title: "区域截图到剪贴板", detail: "按住 Control 再截屏，截图直接保存到剪贴板", keys: ["⌃", "⇧", "⌘", "4"], keywords: ["screenshot clipboard"], officialSource: "102646")
        ]),
        ShortcutCategory(id: .system, [
            .init(id: "system.lock", title: "锁定屏幕", detail: "离开座位时快速锁屏", keys: ["⌃", "⌘", "Q"], keywords: ["lock screen"], officialSource: "102650"),
            .init(id: "system.forceQuit", title: "强制退出", detail: "打开强制退出窗口，处理无响应的 App", keys: ["⌥", "⌘", "Esc"], keywords: ["force quit"], officialSource: "102650"),
            .init(id: "system.input", title: "切换输入法", detail: "在多个输入源之间选择上一个或下一个输入法", keys: ["⌃", "Space"], keywords: ["input method"], officialSource: "102650"),
            .init(id: "system.appsLauncher", title: "显示所有应用", detail: "macOS 26 及以上显示或隐藏“App”，较低版本打开启动台", keys: ["Fn", "⇧", "A"], keywords: ["launchpad", "apps", "启动台"], officialSource: "102650"),
            .init(id: "system.dock", title: "显示或隐藏程序坞", detail: "需要更大工作区时暂时隐藏程序坞", keys: ["⌥", "⌘", "D"], keywords: ["dock"], officialSource: "102650"),
            .init(id: "system.brightnessDown", title: "调低屏幕亮度", detail: "按下顶行的调低亮度键，降低屏幕亮度", keys: ["F1"], keywords: ["brightness down"], officialSource: "apdab672d5e9"),
            .init(id: "system.brightnessUp", title: "调高屏幕亮度", detail: "按下顶行的调高亮度键，提高屏幕亮度", keys: ["F2"], keywords: ["brightness up"], officialSource: "apdab672d5e9"),
            .init(id: "system.mute", title: "静音", detail: "按下静音键，关闭声音输出", keys: ["F10"], keywords: ["mute"], officialSource: "apdab672d5e9"),
            .init(id: "system.volumeDown", title: "调低音量", detail: "按下音量键，调低一格音量", keys: ["F11"], keywords: ["volume down"], officialSource: "apdab672d5e9"),
            .init(id: "system.volumeUp", title: "调高音量", detail: "按下音量键，调高一格音量", keys: ["F12"], keywords: ["volume up"], officialSource: "apdab672d5e9")
        ])
    ]
}
