#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
PROJECT_DIR="${SCRIPT_DIR:h}"
VERSION="${1:-0.1.0}"
ARCH="${2:-$(uname -m)}"
APP_NAME="AI Usage Banner"
APP_PATH="${PROJECT_DIR}/dist/${APP_NAME}.app"
ZIP_PATH="${PROJECT_DIR}/dist/AIUsageBanner-v${VERSION}-${ARCH}.zip"

swift build --package-path "${PROJECT_DIR}" -c release --arch "${ARCH}"
BIN_DIR="$(swift build --package-path "${PROJECT_DIR}" -c release --arch "${ARCH}" --show-bin-path)"

rm -rf "${APP_PATH}"
mkdir -p "${APP_PATH}/Contents/MacOS" "${APP_PATH}/Contents/Resources"
cp "${BIN_DIR}/AIUsageBanner" "${APP_PATH}/Contents/MacOS/AIUsageBanner"
cp "${PROJECT_DIR}/Resources/Info.plist" "${APP_PATH}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "${APP_PATH}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION//./}" "${APP_PATH}/Contents/Info.plist"
xattr -cr "${APP_PATH}"
codesign --force --deep --sign - "${APP_PATH}"

rm -f "${ZIP_PATH}"
ditto -c -k --sequesterRsrc --keepParent "${APP_PATH}" "${ZIP_PATH}"
echo "${ZIP_PATH}"
