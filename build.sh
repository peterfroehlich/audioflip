#!/bin/bash
# Build AudioFlip.app bundle (release) and ad-hoc sign it.
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="AudioFlip"
BUILD_CONFIG="release"
BUNDLE="build/${APP_NAME}.app"

echo "==> generating app icon"
mkdir -p build
swift scripts/generate_icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns

echo "==> swift build (${BUILD_CONFIG}, arm64)"
swift build -c "${BUILD_CONFIG}" --arch arm64

BIN_PATH="$(swift build -c "${BUILD_CONFIG}" --arch arm64 --show-bin-path)/${APP_NAME}"

echo "==> assembling ${BUNDLE}"
rm -rf "${BUNDLE}"
mkdir -p "${BUNDLE}/Contents/MacOS"
mkdir -p "${BUNDLE}/Contents/Resources"

cp "${BIN_PATH}" "${BUNDLE}/Contents/MacOS/${APP_NAME}"
cp Info.plist "${BUNDLE}/Contents/Info.plist"
cp build/AppIcon.icns "${BUNDLE}/Contents/Resources/AppIcon.icns"

echo "==> ad-hoc codesign"
codesign --force --deep --sign - "${BUNDLE}"

echo "==> done: ${BUNDLE}"
echo "    Run:  open ${BUNDLE}"
echo "    (For launch-at-login the app must live in a stable location, e.g. /Applications.)"
