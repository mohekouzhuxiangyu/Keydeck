#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/.build"
SDK="$(xcrun --show-sdk-path)"
MACRO_PLUGIN_PATH="/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins"
PLUGIN_FLAGS=()
if [ -d "$MACRO_PLUGIN_PATH" ]; then
  PLUGIN_FLAGS=(-plugin-path "$MACRO_PLUGIN_PATH")
fi

mkdir -p "$BUILD"

swiftc \
  -swift-version 5 \
  -parse-as-library \
  -target arm64-apple-macos13.0 \
  -sdk "$SDK" \
  "${PLUGIN_FLAGS[@]+"${PLUGIN_FLAGS[@]}"}" \
  -framework SwiftUI \
  -framework AppKit \
  "$ROOT/Sources/Models.swift" \
  "$ROOT/Sources/OfficialData.swift" \
  "$ROOT/scripts/official-shortcuts.swift" \
  -o "$BUILD/official-shortcuts"

cd "$ROOT"
KEYDECK_ROOT="$ROOT" "$BUILD/official-shortcuts" "${1:-verify}"
