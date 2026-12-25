#!/usr/bin/env bash
# 在 macOS（已安装 Xcode / Command Line Tools）上运行，生成可侧载的 WiseInlines.ipa
# 用法：bash build_ipa.sh
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="WiseInlines"
MIN_IOS="13.0"
OUT_DIR="$PWD/build"
APP_DIR="$OUT_DIR/Payload/$APP_NAME.app"

if ! command -v xcrun >/dev/null 2>&1; then
  echo "[错误] 未找到 xcrun：请在 macOS 上安装 Xcode 或 Xcode Command Line Tools 后运行本脚本。"
  exit 1
fi

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
echo "使用 iOS SDK: $SDK"

rm -rf "$OUT_DIR"
mkdir -p "$APP_DIR"

echo "编译 Swift 源码（arm64）..."
xcrun --sdk iphoneos swiftc \
  -target "arm64-apple-ios${MIN_IOS}" \
  -sdk "$SDK" \
  -O \
  "WiseInlines/main.swift" \
  -o "$APP_DIR/$APP_NAME"

cp "WiseInlines/Info.plist" "$APP_DIR/Info.plist"
cp "WiseInlines/AppIcon60x60@2x.png" "$APP_DIR/AppIcon60x60@2x.png"
cp "WiseInlines/AppIcon60x60@3x.png" "$APP_DIR/AppIcon60x60@3x.png"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --sign - "$APP_DIR" >/dev/null 2>&1 || true
fi

cd "$OUT_DIR"
rm -f ../WiseInlines.ipa
zip -qry ../WiseInlines.ipa Payload
cd ..
rm -rf "$OUT_DIR"

echo "======================================================"
echo "已生成: $(pwd)/WiseInlines.ipa"
echo "安装方式: 用 Sideloadly / AltStore / Apple Configurator 安装到 iPhone（会使用你的 Apple ID 重签）。"
echo "首次打开 App 后，在顶部地址栏输入电脑局域网地址，例如 http://192.168.1.100:3000"
echo "======================================================"
