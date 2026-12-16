#!/usr/bin/env bash
# Build Keyflux.app — a native macOS wrapper for app.html.
# Requires only the Xcode Command Line Tools (swiftc, sips, iconutil).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="$ROOT/dist"
APP="$OUT/Keyflux.app"
BIN="$HERE/Keyflux.build"

echo "==> compiling Swift wrapper"
swiftc -O -swift-version 5 \
  -framework Cocoa -framework WebKit -framework Network \
  -o "$BIN" "$HERE/main.swift"

echo "==> assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Keyflux"
cp "$HERE/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/app.html" "$APP/Contents/Resources/app.html"
if [ -f "$ROOT/version.json" ]; then
  cp "$ROOT/version.json" "$APP/Contents/Resources/version.json"
  # Keep the bundle version in step with the app's own version.json.
  VER="$(/usr/bin/python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$ROOT/version.json")"
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VER" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VER" "$APP/Contents/Info.plist"
fi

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
