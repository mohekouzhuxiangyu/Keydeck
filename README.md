# Keydeck

Keydeck 是一款原生 macOS 菜单栏小工具：把常用的 MacBook 快捷键整理成可随时呼出的右侧边栏清单。鼠标悬停在任意一条快捷键上时，侧边栏左侧会弹出虚拟 MacBook 键盘并点亮对应按键，帮助新手直观看到“该按哪些键”。

使用 SwiftUI + AppKit 编写，无第三方依赖，不联网，所有偏好只保存在本机。

## 功能

- **快捷键清单**：7 个功能分类、64 条常用快捷键，覆盖复制粘贴、访达、窗口与多任务、截图与录屏、浏览器、文本编辑和系统控制。
- **全局呼出**：默认按 `⌥ Space` 呼出或收起侧边栏；可在菜单栏切换为 `⌥ ⌘ K`、`⌃ ⌥ Space`、`⌥ ⌘ Space`。
- **虚拟键盘高亮**：悬停快捷键卡片时显示虚拟键盘并点亮按键。
  - **蓝色实心键**：需要按下的键。
  - **琥珀色虚线键**：左右两侧同名修饰键（`⌘`、`⌥`、`⇧`）的替代键，左右任选一侧按下即可，不需要同时按两边。
  - `⌃`、空格、方向键、功能键、数字范围 `1…9` 等均有对应高亮。
- **搜索**：支持中文标题/描述/分类搜索，也支持按键组合精确匹配，例如 `截图`、`command c`、`cmd+c`、`⇧⌘4`。
- **收藏与进度**：可标记“已掌握”、收藏常用快捷键，进度和收藏持久保存在本机。
- **面板行为**：默认固定显示，点右上角图钉可取消固定；按 `Esc`、`⌘W` 或再次按全局快捷键可收起。
- **菜单栏常驻**：`LSUIElement` 应用，不占用程序坞；菜单栏可切换呼出快捷键、随机学一条、重置学习进度。

## 安装

需要 **macOS 13 Ventura 或更新版本**，支持 Apple Silicon 与 Intel（通用二进制）。

打包生成安装包：

```bash
./scripts/package.sh
```

产物位于 `dist/`：

- `Keydeck-<版本>.dmg`：打开后把 Keydeck 拖入 Applications。
- `Keydeck-<版本>.zip`：解压得到 `Keydeck.app`。
- `安装说明.txt`：安装与首次打开说明。
- `SHA256SUMS.txt`：安装包校验和。

> 本项目未使用 Apple Developer ID 签名与公证，其他 Mac 首次打开时可能被 Gatekeeper 拦截：
>
> - macOS 13 / 14：右键点按 Keydeck，选择“打开”。
> - macOS 15 及以上：打开“系统设置 → 隐私与安全性”，点“仍要打开”。
> - 若提示“已损坏”：运行 `xattr -dr com.apple.quarantine /Applications/Keydeck.app`。

## 使用

- 按 `⌥ Space` 呼出或收起侧边栏，或点击菜单栏的「⌘ Keydeck」。
- 把鼠标移到快捷键卡片上查看虚拟键盘指引，移开后浮层自动收起。
- 侧边栏内按 `⌘F` 聚焦搜索，`Esc` 或 `⌘W` 收起。

## 从源码构建

环境要求：macOS 13+，已安装 Xcode 或 Command Line Tools（需要 Swift 工具链与 macOS SDK）。

```bash
# 运行逻辑测试（快捷键数据、搜索、筛选、收藏/进度持久化、虚拟键盘映射、全局热键）
./scripts/test.sh

# 编译通用二进制并组装 Keydeck.app
./scripts/build.sh

# 生成 DMG、ZIP 与校验和
./scripts/package.sh
```

构建脚本会分别以 `arm64` 和 `x86_64` 目标编译，再用 `lipo` 合并为通用二进制，并以 ad-hoc 方式签名。应用图标由 `scripts/make_icon.swift` 生成到 `.build/AppIcon.icns`。

## 项目结构

```text
Sources/
  KeydeckApp.swift      应用入口、菜单栏与 AppDelegate
  PanelController.swift 侧边栏面板、虚拟键盘浮层窗口管理与全局事件
  AppStore.swift        筛选、搜索、收藏、已掌握进度与悬停状态
  ContentView.swift     侧边栏界面
  KeyboardLayout.swift  虚拟键盘键位定义与主键/替代键高亮映射
  KeyboardHUD.swift     虚拟键盘浮层界面与图例
  Models.swift          快捷键目录与数据模型
  HotKey.swift          Carbon 全局快捷键注册
  Design.swift          配色、键帽与背景组件
Resources/
  Info.plist            应用信息（最低 macOS 13，LSUIElement）
Tests/
  StoreTests.swift      逻辑层与映射层测试
scripts/
  build.sh              通用二进制构建
  test.sh               测试
  package.sh            DMG / ZIP / 校验和打包
  make_icon.swift       应用图标生成
```

## 许可

[MIT](LICENSE)
