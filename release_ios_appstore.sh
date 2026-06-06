#!/usr/bin/env bash
# 链记 — App Store 发布（Flutter IPA + fastlane deliver）
# 用法：在仓库根目录执行 ./release_ios_appstore.sh
#
# 前置：配置 source/src/ios/fastlane/.env（见 .env.example）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/source/src"
IOS="$SRC/ios"
FASTLANE_DIR="$IOS/fastlane"

export PATH="/opt/homebrew/bin:$PATH"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

if [[ ! -f "$FASTLANE_DIR/.env" ]]; then
  echo "错误：未找到 $FASTLANE_DIR/.env" >&2
  echo "请复制 .env.example 并填写 ASC_KEY_ID / ASC_ISSUER_ID / ASC_KEY_FILE" >&2
  exit 1
fi

# fastlane 自动加载 fastlane/.env
cd "$IOS"
echo ">> pubspec version: $(grep '^version:' "$SRC/pubspec.yaml" | head -1)"
MODE="${1:-upload}"
case "$MODE" in
  upload)
    echo ">> fastlane ios upload（上传已有 IPA，默认跳过重新构建）"
    exec fastlane ios upload
    ;;
  release)
    echo ">> fastlane ios release（重新构建 IPA 并上传）"
    exec fastlane ios release
    ;;
  beta)
    echo ">> fastlane ios beta（构建并上传 TestFlight）"
    exec fastlane ios beta
    ;;
  *)
    echo "用法: $0 [upload|release|beta]" >&2
    exit 1
    ;;
esac
