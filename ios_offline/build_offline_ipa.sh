#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

NM_ZIP_URL="https://github.com/nodejs-mobile/nodejs-mobile/releases/download/v18.20.4/nodejs-mobile-v18.20.4-ios.zip"
PAYLOAD_BASE_URL="https://github.com/panxinkai/wiseinlines-ipa-builder/releases/download/webapp-v1"
PARTS=(webapp_1_code.zip webapp_2_tw.zip webapp_3_r.zip webapp_4_m_a.zip webapp_5_m_b.zip)

echo "=== 1. Fetch NodeMobile iOS runtime (v18.20.4) ==="
mkdir -p Vendor
if [ ! -d "Vendor/NodeMobile.xcframework" ]; then
  curl -L --fail --retry 3 --retry-delay 3 -o Vendor/nm_ios.zip "$NM_ZIP_URL"
  unzip -q -o Vendor/nm_ios.zip -d Vendor
  rm -f Vendor/nm_ios.zip
fi
test -d Vendor/NodeMobile.xcframework/ios-arm64/NodeMobile.framework
ls -lh Vendor/NodeMobile.xcframework/ios-arm64/NodeMobile.framework/NodeMobile

echo "=== 2. Fetch webapp payload parts ==="
mkdir -p tmp_parts webapp
for fn in "${PARTS[@]}"; do
  if [ ! -f "tmp_parts/$fn" ]; then
    curl -L --fail --retry 4 --retry-delay 5 --max-time 1800 -o "tmp_parts/$fn" "$PAYLOAD_BASE_URL/$fn"
  fi
  unzip -q -o "tmp_parts/$fn" -d webapp
done

test -f webapp/server.js
test -f webapp/data/db.json
test -d webapp/mirror/_r
test -d webapp/mirror/_m
test -d webapp/mirror/textbook-words
du -sh webapp webapp/mirror/*

echo "=== 3. Build offline iOS app with xcodebuild ==="
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path

xcodebuild \
  -project WiseInlines.xcodeproj \
  -scheme WiseInlines \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$PWD/build/DerivedData" \
  CODE_SIGNING_ALLOWED=NO \
  build

APP_SRC="$PWD/build/DerivedData/Build/Products/Release-iphoneos/WiseInlines.app"
test -d "$APP_SRC"

mkdir -p "$APP_SRC/Frameworks"
if [ ! -d "$APP_SRC/Frameworks/NodeMobile.framework" ]; then
  cp -R Vendor/NodeMobile.xcframework/ios-arm64/NodeMobile.framework "$APP_SRC/Frameworks/NodeMobile.framework"
fi

echo "=== Link info ==="
otool -L "$APP_SRC/WiseInlines" || true
otool -l "$APP_SRC/WiseInlines" | grep -A2 LC_RPATH || true

rm -rf "$APP_SRC/webapp"
cp -R webapp "$APP_SRC/webapp"
test -f "$APP_SRC/webapp/server.js"

echo "=== 4. Package unsigned IPA ==="
rm -rf build/Payload WiseInlines.ipa
mkdir -p build/Payload
cp -R "$APP_SRC" build/Payload/WiseInlines.app

cd build
zip -q -r ../WiseInlines.ipa Payload
cd ..

ls -lh WiseInlines.ipa
unzip -l WiseInlines.ipa | head -25
