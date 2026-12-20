#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/Keydeck.app"
BUILD="$ROOT/.build"
DIST="$ROOT/dist"
INFO="$ROOT/Resources/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO")"

if [ ! -f "$BUILD/AppIcon.icns" ]; then
  echo "→ Generating app icon…"
  (cd "$ROOT" && swift scripts/make_icon.swift >/dev/null)
fi

"$ROOT/scripts/build.sh"

rm -rf "$DIST"
mkdir -p "$DIST"

STAGE="$BUILD/dmg-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Keydeck.app"
ln -s /Applications "$STAGE/Applications"

cat > "$STAGE/安装说明.txt" <<EOF
Keydeck — MacBook 快捷键清单 v${VERSION}

【安装】
1. 把 Keydeck 拖到右侧的 Applications（应用程序）文件夹。
2. 在“应用程序”中打开 Keydeck。

【首次打开被系统拦截时】
本应用没有 Apple 开发者签名和公证，macOS 可能提示“无法验证开发者”。
· macOS 13 / 14：在“应用程序”中右键（或按住 Control 点按）Keydeck，选择“打开”，再点“打开”。
· macOS 15 及更新版本：打开“系统设置 → 隐私与安全性”，向下找到 Keydeck 的安全提示，点“仍要打开”，输入密码后再点“打开”。
· 如果提示“已损坏，无法打开”，请打开“终端”运行下面这行命令，然后重新打开应用：
    xattr -dr com.apple.quarantine /Applications/Keydeck.app

【使用】
· 全局快捷键：⌥ Space（Option + Space）呼出或收起侧边栏。
· 菜单栏入口：屏幕右上角的“⌘ Keydeck”，可在菜单中切换呼出快捷键。
· 键盘指引：把鼠标移到任意一条快捷键卡片上，侧边栏左侧会弹出虚拟键盘并点亮对应按键；鼠标移开即收起。
  蓝色实心键表示需要按下；琥珀色虚线键是左右两侧同名修饰键的替代键，按任意一边即可，不需要同时按两边。
· 侧边栏默认固定显示，点右上角图钉可取消固定；按 Esc、⌘W 或再按一次快捷键可收起。
· 应用常驻菜单栏，不显示程序坞图标。退出请用菜单栏“退出 Keydeck”。

【系统要求】
· macOS 13 Ventura 或更新版本
· Apple Silicon（M 系列）或 Intel 处理器（通用二进制）

【卸载】
在菜单栏退出 Keydeck，然后把“应用程序”中的 Keydeck 拖到废纸篓即可。
如需同时清除偏好设置，可在终端运行：defaults delete com.keydeck.app
EOF

DMG="$DIST/Keydeck-${VERSION}.dmg"
ZIP="$DIST/Keydeck-${VERSION}.zip"

echo "→ Building DMG…"
hdiutil create -volname "Keydeck ${VERSION}" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

echo "→ Building ZIP…"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
cp "$STAGE/安装说明.txt" "$DIST/安装说明.txt"

(cd "$DIST" && shasum -a 256 "Keydeck-${VERSION}.dmg" "Keydeck-${VERSION}.zip" > SHA256SUMS.txt)

echo "✓ Packaged Keydeck ${VERSION}"
ls -lh "$DIST"
