#!/bin/bash
# Baut Klappbar aus den Quellen und legt die App nach /Applications.
# Mit "--zip" entsteht stattdessen nur Klappbar.zip im Ordner dist.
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

echo "Kompiliere ..."
xcrun --sdk macosx clang -c -O2 -fobjc-arc -target "$TARGET" -DHIDDENBAR_NATIVE_VISIBILITY=1 \
  Sources/HBNativeVisibilityShim.m -o "$OUT/shim.o"
xcrun --sdk macosx swiftc -O -swift-version 5 -module-name Klappbar -target "$TARGET" \
  -import-objc-header Sources/HBNativeVisibilityShim.h \
  Sources/*.swift "$OUT/shim.o" -o "$APP/Contents/MacOS/Klappbar"
# Beide Lizenztexte gehören in jede weitergegebene Kopie der App.
mkdir -p "$APP/Contents/Resources"
cp LICENSE LICENSE-HiddenBar.txt "$APP/Contents/Resources/"
codesign --force --sign - "$APP"

if [ "${1:-}" = "--zip" ]; then
  mkdir -p dist
  ditto -c -k --keepParent "$APP" dist/Klappbar.zip
  echo "Fertig: dist/Klappbar.zip"
  exit 0
fi

echo "Installiere nach $DEST ..."
pkill -x Klappbar 2>/dev/null && sleep 1 || true
rm -rf "$DEST"
cp -R "$APP" "$DEST"
open "$DEST"
echo "Fertig. Der Ordner erscheint in der Menüleiste."
