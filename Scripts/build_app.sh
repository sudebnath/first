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

# Sign the bundle so macOS treats it as one consistent app. Without this,
# an unsigned/ad-hoc-varying binary can make macOS silently drop the
# Accessibility permission grant on every rebuild (Klack looks "checked" in
# Privacy & Security but stops receiving key events). If you have a local
# "Klack" codesigning certificate (see README), it's used for a stable
# identity that survives rebuilds; otherwise we fall back to ad-hoc signing.
if command -v codesign >/dev/null 2>&1; then
    STABLE_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | grep -m1 -o '"[^"]*Klack[^"]*"' | tr -d '"' || true)"
    if [ -n "${STABLE_IDENTITY}" ]; then
        echo "Signing with local identity: ${STABLE_IDENTITY}"
        codesign --force --deep --sign "${STABLE_IDENTITY}" "${APP_DIR}"
    else
        echo "No local 'Klack' codesigning identity found; using ad-hoc signing."
        echo "Accessibility permission may need to be re-granted after each"
        echo "rebuild. See README for how to create a stable local certificate."
        codesign --force --deep --sign - "${APP_DIR}"
    fi
fi

echo "Built ${APP_DIR}"
echo "Move it to /Applications and launch it, then grant Accessibility"
echo "access when macOS prompts (System Settings > Privacy & Security >"
echo "Accessibility)."
