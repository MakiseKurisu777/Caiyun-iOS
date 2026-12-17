#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
BUILD_DIR="$ROOT/Build"

read_set() {
  grep -E "^$1[[:space:]]*=" BuildSettings.xcconfig | sed -E 's/^[^=]*=[[:space:]]*//' | tr -d '\r' | head -n 1
}

MARKETING_VERSION="$(read_set MARKETING_VERSION)"
CURRENT_PROJECT_VERSION="$(read_set CURRENT_PROJECT_VERSION)"
echo "Caiyun version: ${MARKETING_VERSION} (build ${CURRENT_PROJECT_VERSION})"

ICON="Caiyun/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
if [ ! -f "$ICON" ]; then
  echo "Generating AppIcon.png ..."
  mkdir -p "$(dirname "$ICON")"
  xcrun swift Scripts/make-icon.swift "$ICON"
fi

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

LOG="$BUILD_DIR/xcodebuild.log"
set +e
xcodebuild \
  -project Caiyun.xcodeproj \
  -target Caiyun \
  -configuration Release \
  -sdk iphoneos \
  SYMROOT="$BUILD_DIR/products" \
  OBJROOT="$BUILD_DIR/obj" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  ENABLE_BITCODE=NO \
  build > "$LOG" 2>&1
STATUS=$?
set -e
tail -n 40 "$LOG"
if [ $STATUS -ne 0 ]; then
  echo "---- COMPILE ERRORS ----"
  grep -nE "error:|fatal error:|BUILD FAILED" "$LOG" | head -n 60 || true
  exit $STATUS
fi

APP="$BUILD_DIR/products/Release-iphoneos/Caiyun.app"
if [ ! -d "$APP" ]; then
  echo "未找到构建产物: $APP"
  exit 1
fi

PLIST="$APP/Info.plist"
check_plist() {
  local key="$1" expected="$2" actual
  actual="$(/usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" 2>/dev/null || true)"
  if [ "$actual" != "$expected" ]; then
    echo "Info.plist 校验失败: $key = '$actual'，期望 '$expected'"
    exit 1
  fi
}
check_plist CFBundleIdentifier "local.caiyun.ios"
check_plist CFBundleShortVersionString "$MARKETING_VERSION"
check_plist CFBundleVersion "$CURRENT_PROJECT_VERSION"
check_plist CFBundleDisplayName "彩云"
check_plist MinimumOSVersion "18.0"
check_plist "UIDeviceFamily:0" "1"
check_plist "UIDeviceFamily:1" "2"
echo "Binary architectures: $(lipo -archs "$APP/Caiyun")"

WORK="$BUILD_DIR/ipa"
rm -rf "$WORK"
mkdir -p "$WORK/Payload"
cp -R "$APP" "$WORK/Payload/"
IPA_NAME="Caiyun-${MARKETING_VERSION}-build${CURRENT_PROJECT_VERSION}-unsigned.ipa"
IPA_PATH="$BUILD_DIR/$IPA_NAME"
(cd "$WORK" && zip -qry "$IPA_PATH" Payload)
rm -rf "$WORK"
ls -lh "$IPA_PATH"
unzip -l "$IPA_PATH" | head -n 12