#!/usr/bin/env bash
# Builds build/FlexCam.app. Usage: ./build.sh [--run]
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${CONFIG:-release}"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

APP="build/FlexCam.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/FlexCam" "$APP/Contents/MacOS/FlexCam"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp Resources/Anatomy/Anatomy.bin "$APP/Contents/Resources/"
# The standard About window shows Credits.rtf, which carries the anatomy figure's CC BY attribution.
cp Resources/Credits.rtf "$APP/Contents/Resources/"

# A stable identity keeps the camera permission across rebuilds; ad-hoc signing re-prompts each time.
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/ {print $2; exit}')}"
codesign --force --sign "${IDENTITY:--}" "$APP"
echo "Built $APP (signed with: ${IDENTITY:-ad-hoc})"

if [[ "${1:-}" == "--run" ]]; then
  open "$APP"
fi
