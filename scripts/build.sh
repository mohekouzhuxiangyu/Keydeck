#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/Keydeck.app"
BUILD="$ROOT/.build"
DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET:-13.0}"
XCODE_TOOLCHAIN="/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain"
XCODE_SDK="/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"
PLUGIN_FLAGS=()
if [ -x "$XCODE_TOOLCHAIN/usr/bin/swiftc" ] && [ -d "$XCODE_SDK" ]; then
  SWIFTC="$XCODE_TOOLCHAIN/usr/bin/swiftc"
  SDK="$XCODE_SDK"
else
  SWIFTC="$(xcrun -f swiftc)"
  SDK="$(xcrun --show-sdk-path)"
  MACRO_PLUGIN_PATH="$XCODE_TOOLCHAIN/usr/lib/swift/host/plugins"
  if [ -d "$MACRO_PLUGIN_PATH" ]; then
    PLUGIN_FLAGS=(-plugin-path "$MACRO_PLUGIN_PATH")
  fi
fi

mkdir -p "$BUILD"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

compile_arch() {
  local arch="$1"
  local output="$2"
  "$SWIFTC" \
    -swift-version 5 \
    -parse-as-library \
    -O \
    -target "${arch}-apple-macos${DEPLOYMENT_TARGET}" \
    -sdk "$SDK" \
    "${PLUGIN_FLAGS[@]+"${PLUGIN_FLAGS[@]}"}" \
    -framework SwiftUI \
    -framework AppKit \
    -framework Carbon \
    -framework QuartzCore \
    "$ROOT"/Sources/*.swift \
    -o "$output"
}

echo "→ Compiling Swift sources (arm64)…"
compile_arch arm64 "$BUILD/Keydeck-arm64"

echo "→ Compiling Swift sources (x86_64)…"
compile_arch x86_64 "$BUILD/Keydeck-x86_64"

echo "→ Creating universal binary…"
lipo -create "$BUILD/Keydeck-arm64" "$BUILD/Keydeck-x86_64" -output "$APP/Contents/MacOS/Keydeck"
chmod +x "$APP/Contents/MacOS/Keydeck"

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [ -f "$BUILD/AppIcon.icns" ]; then
  cp "$BUILD/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

echo "→ Signing (ad-hoc)…"
codesign --force --sign - "$APP" >/dev/null

echo "✓ Built $APP ($(lipo -archs "$APP/Contents/MacOS/Keydeck"), macOS ${DEPLOYMENT_TARGET}+)"
