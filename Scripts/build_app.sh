#!/bin/bash
# Builds a release binary with SwiftPM and wraps it in a minimal .app bundle
# so macOS can grant it Accessibility permission as "Klack" specifically
# (rather than to your terminal app).
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Klack"
BUILD_DIR=".build/release"
DIST_DIR="dist"
APP_DIR="${DIST_DIR}/${APP_NAME}.app"

echo "Building ${APP_NAME} (release)..."
swift build -c release

rm -rf "${DIST_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_DIR}/Contents/MacOS/${APP_NAME}"
cp Resources/Info.plist "${APP_DIR}/Contents/Info.plist"

echo "Built ${APP_DIR}"
echo "Move it to /Applications and launch it, then grant Accessibility"
echo "access when macOS prompts (System Settings > Privacy & Security >"
echo "Accessibility)."
