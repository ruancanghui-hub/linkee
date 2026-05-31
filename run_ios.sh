#!/bin/sh
# 链记 — 运行到 iOS 模拟器 / 真机（Flutter 工程在 source/src）
ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/source/src"

export LANG=en_US.UTF-8
export GEM_HOME="${GEM_HOME:-$HOME/.gem/ruby}"
export GEM_PATH="${GEM_PATH:-$HOME/.gem/ruby}"
export BUNDLE_GEMFILE="${BUNDLE_GEMFILE:-$HOME/cocoapods/Gemfile}"

cd "$SRC" || exit 1
flutter pub get

# 预装 Pods，避免 pod 包装脚本工作目录错误导致找不到 Podfile
if [ -f ios/Podfile ]; then
  (cd ios && "$HOME/.gem/ruby/bin/bundle" exec "$HOME/cocoapods/bin/pod" install) || exit 1
fi

flutter run "$@"

