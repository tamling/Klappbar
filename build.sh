#!/bin/bash
# Builds Klappbar from source and puts the app in /Applications.
# With "--zip" it only creates Klappbar.zip in the dist folder.
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
APP="$OUT/Klappbar.app"
DEST="/Applications/Klappbar.app"
TARGET="$(uname -m)-apple-macos14.0"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/Klappbar.icns "$APP/Contents/Resources/Klappbar.icns"

echo "Compiling ..."
xcrun --sdk macosx clang -c -O2 -fobjc-arc -target "$TARGET" -DHIDDENBAR_NATIVE_VISIBILITY=1 \
  Sources/HBNativeVisibilityShim.m -o "$OUT/shim.o"
xcrun --sdk macosx swiftc -O -swift-version 5 -module-name Klappbar -target "$TARGET" \
  -import-objc-header Sources/HBNativeVisibilityShim.h \
  Sources/*.swift "$OUT/shim.o" -o "$APP/Contents/MacOS/Klappbar"
# Every copy of the app that is passed on must contain both license texts.
mkdir -p "$APP/Contents/Resources"
cp LICENSE LICENSE-HiddenBar.txt "$APP/Contents/Resources/"
# The hardened runtime keeps other programs from loading code into Klappbar and thereby
# using its Accessibility permission.
codesign --force --options runtime --sign - "$APP"

if [ "${1:-}" = "--zip" ]; then
  mkdir -p dist
  ditto -c -k --keepParent "$APP" dist/Klappbar.zip
  echo "Done: dist/Klappbar.zip"
  exit 0
fi

echo "Installing to $DEST ..."
pkill -x Klappbar 2>/dev/null && sleep 1 || true
rm -rf "$DEST"
cp -R "$APP" "$DEST"
open "$DEST"
echo "Done. The folder appears in the menu bar."
