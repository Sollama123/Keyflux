#!/usr/bin/env bash
# Build LockIn100.app — a native macOS wrapper for index.html.
# Requires only the Xcode Command Line Tools (swiftc, sips, iconutil).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="$ROOT/dist"
APP="$OUT/LockIn100.app"
BIN="$HERE/LockIn100.build"

echo "==> compiling Swift wrapper"
swiftc -O -swift-version 5 \
  -framework Cocoa -framework WebKit -framework Network \
  -o "$BIN" "$HERE/main.swift"

echo "==> assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/LockIn100"
cp "$HERE/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/index.html" "$APP/Contents/Resources/index.html"

if [ -f "$HERE/AppIcon.png" ]; then
  echo "==> generating AppIcon.icns"
  ICONSET="$HERE/AppIcon.iconset"
  rm -rf "$ICONSET"; mkdir -p "$ICONSET"
  for s in 16 32 128 256 512; do
    sips -z "$s" "$s" "$HERE/AppIcon.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  done
  sips -z 32   32   "$HERE/AppIcon.png" --out "$ICONSET/icon_16x16@2x.png"   >/dev/null
  sips -z 64   64   "$HERE/AppIcon.png" --out "$ICONSET/icon_32x32@2x.png"   >/dev/null
  sips -z 256  256  "$HERE/AppIcon.png" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
  sips -z 1024 1024 "$HERE/AppIcon.png" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$ICONSET"
fi

echo "==> ad-hoc code signing"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || echo "   (skipped)"

rm -f "$BIN"
echo "==> done: $APP"
