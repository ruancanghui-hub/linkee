#!/usr/bin/env bash
# 打开 iOS Simulator 并在模拟器上运行本 Flutter 应用。
#
# 用法（请在任意目录下用「脚本绝对路径」或「从仓库根目录」调用）:
#   bash /path/to/02_flutter_app/scripts/run_ios_simulator.sh
#   ./scripts/run_ios_simulator.sh          # 在仓库根目录
#   ./run_ios_simulator.sh                    # 在 scripts 目录内
#   ./scripts/run_ios_simulator.sh -d "iPhone 16"
#
# 环境变量:
#   SIMULATOR_BOOT_WAIT  打开 Simulator 后等待秒数（默认 5）
#
# 说明: 请勿用 `sh ./run_ios_simulator.sh`（部分系统 sh 非 bash，且 $0 解析易错）；本脚本需 bash。
# 若在别处克隆过 CocoaPods 源码并用 Bundler（~/cocoapods），请先确保 `which pod` 指向 brew/system，
# 否则 Flutter 内置的 pod install 可能误报 No Podfile（见脚本内 unset BUNDLE_GEMFILE / PATH 调整）。
# Supabase: 在末尾加 --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
set -euo pipefail

if [[ -z "${BASH_VERSION:-}" ]]; then
  echo "请使用 bash 运行: bash $0 $*" >&2
  exit 1
fi

# 脚本所在目录（绝对路径），不依赖当前工作目录
_script_path="${BASH_SOURCE[0]}"
case "$_script_path" in
  /*) ;;
  *) _script_path="$PWD/$_script_path" ;;
esac
SCRIPT_DIR="$(cd "$(dirname "$_script_path")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
IOS_DIR="$ROOT/ios"

cd "$ROOT"

PUBSPEC="$ROOT/pubspec.yaml"
PUBSPEC_BACKUP=""
OCR_SERVICE="$ROOT/lib/core/services/image_ocr_service.dart"
OCR_SERVICE_BACKUP=""

SIMULATOR_DART_DEFINES=()

_restore_simulator_build() {
  if [[ -n "$OCR_SERVICE_BACKUP" && -f "$OCR_SERVICE_BACKUP" ]]; then
    cp "$OCR_SERVICE_BACKUP" "$OCR_SERVICE"
    rm -f "$OCR_SERVICE_BACKUP"
  fi
  if [[ -n "$PUBSPEC_BACKUP" && -f "$PUBSPEC_BACKUP" ]]; then
    cp "$PUBSPEC_BACKUP" "$PUBSPEC"
    rm -f "$PUBSPEC_BACKUP"
    flutter pub get >/dev/null 2>&1 || true
  fi
}

# google_mlkit 无 arm64 模拟器 slice；模拟器启动时临时移除依赖并切换 OCR stub。
_prepare_simulator_build() {
  trap _restore_simulator_build EXIT INT TERM

  if grep -q 'google_mlkit_text_recognition' "$PUBSPEC" 2>/dev/null; then
    PUBSPEC_BACKUP="$(mktemp)"
    cp "$PUBSPEC" "$PUBSPEC_BACKUP"
    grep -v 'google_mlkit_text_recognition' "$PUBSPEC_BACKUP" >"$PUBSPEC"
    echo ">> 模拟器模式：临时移除 google_mlkit（OCR 在模拟器上不可用）"
  fi

  OCR_SERVICE_BACKUP="$(mktemp)"
  cp "$OCR_SERVICE" "$OCR_SERVICE_BACKUP"
  cp "$ROOT/lib/core/services/image_ocr_service.simulator.dart" "$OCR_SERVICE"
  echo ">> 模拟器模式：使用 OCR stub"
}

_pick_ios_simulator_id() {
  python3 - <<'PY'
import json, subprocess, sys
raw = subprocess.check_output(["flutter", "devices", "--machine"], text=True)
devices = json.loads(raw)
ios_sims = [d for d in devices if d.get("emulator") and d.get("targetPlatform") == "ios"]
if not ios_sims:
    sys.exit(1)
print(ios_sims[0]["id"])
PY
}

_prepare_simulator_build

# Flutter 会再调用一次 `pod install`，工作目录应为 ios；若 PATH 里先是「bundle exec / 源码目录」里的 pod，
# 可能在不正确的 Bundler 上下文里执行，误报 No Podfile（常见于本机 ~/cocoapods 开发与 Gemfile）。
unset BUNDLE_GEMFILE || true
unset RUBYOPT || true

# 从 PATH 去掉 ~/.local/bin，避免「源码目录 + Bundler」里的 pod 先于系统 pod（常见 ~/cocoapods），
# 导致 Flutter 内置 pod install 在错误上下文报 No Podfile。
_strip_home_local_bin_from_path() {
  local out=""
  local d
  local _saved_ifs="$IFS"
  IFS=':'
  # shellcheck disable=SC2086
  set +u
  for d in ${PATH}; do
    [[ -z "$d" ]] && continue
    [[ "$d" == "${HOME}/.local/bin" ]] && continue
    out="${out:+$out:}$d"
  done
  set -u
  IFS="$_saved_ifs"
  printf '%s' "$out"
}

# 优先用 homebrew pod；若不存在，尝试用 ~/.local/bin/pod（wrapper 版），需要加 shim 解决 cd 问题
if [[ -x "/opt/homebrew/bin/pod" ]] || [[ -x "/usr/local/bin/pod" ]]; then
  export PATH="/opt/homebrew/bin:/usr/local/bin:$(_strip_home_local_bin_from_path)"
elif [[ -x "${HOME}/.local/bin/pod" ]]; then
  # ~/.local/bin/pod 是 cocoapods 源码 wrapper，Flutter 调用它时会 cd ~/cocoapods 导致找不到 Podfile。
  # 用 shim 拦截并自动注入 --project-directory。
  _shim_dir="$(mktemp -d)"
  cat > "$_shim_dir/pod" << 'SHIM'
#!/bin/bash
export LANG=en_US.UTF-8
export GEM_HOME=~/.gem/ruby
export GEM_PATH=~/.gem/ruby
ORIGINAL_PWD="$PWD"
ARGS=("$@")
if [[ "${ARGS[0]}" == "install" ]]; then
    has_proj=false
    for arg in "${ARGS[@]}"; do [[ "$arg" == --project-directory* ]] && has_proj=true; done
    if [[ "$has_proj" == false ]]; then
        ARGS=("install" "--project-directory=$ORIGINAL_PWD" "${ARGS[@]:1}")
    fi
fi
cd ~/cocoapods
~/.gem/ruby/bin/bundle exec bin/pod "${ARGS[@]}"
SHIM
  chmod +x "$_shim_dir/pod"
  export PATH="$_shim_dir:/opt/homebrew/bin:/usr/local/bin:$(_strip_home_local_bin_from_path)"
  echo ">> 使用 ~/.local/bin/pod wrapper（已加 shim）"
else
  echo "!! 未找到 pod。请安装 CocoaPods，例如: brew install cocoapods" >&2
  exit 1
fi

if ! command -v pod >/dev/null 2>&1; then
  echo "!! pod 仍无法找到，请检查安装。" >&2
  exit 1
fi
_pod_exe="$(command -v pod)"

WAIT="${SIMULATOR_BOOT_WAIT:-5}"

echo ">> ROOT=$ROOT"
echo ">> pwd=$(pwd)"
echo ">> pod=$_pod_exe"

echo ">> open Simulator.app"
open -a Simulator

echo ">> wait ${WAIT}s for simulator to register"
sleep "$WAIT"

# shellcheck source=load_supabase_env.sh
source "$SCRIPT_DIR/load_supabase_env.sh"

echo ">> flutter pub get"
flutter pub get

if [[ ! -f "$IOS_DIR/Podfile" ]]; then
  echo "!! 未找到 Podfile: $IOS_DIR/Podfile" >&2
  exit 1
fi

# flutter build 会自行 pod install；此处不再单独跑 pod install，避免与 Flutter 内置流程冲突。

# 未指定设备时自动选择 iOS 模拟器
_has_device=false
_sim_id=""
_run_args=()
_i=1
while [[ $_i -le $# ]]; do
  _arg="${!_i}"
  case "$_arg" in
    -d|--device-id)
      _has_device=true
      _i=$((_i + 1))
      _sim_id="${!_i:-}"
      _i=$((_i + 1))
      ;;
    --device-id=*)
      _has_device=true
      _sim_id="${_arg#--device-id=}"
      _i=$((_i + 1))
      ;;
    *)
      _run_args+=("$_arg")
      _i=$((_i + 1))
      ;;
  esac
done

if [[ "$_has_device" == false ]]; then
  _sim_id="$(_pick_ios_simulator_id)" || {
    echo "!! 未找到 iOS 模拟器，请先在 Simulator.app 中创建/启动设备。" >&2
    exit 1
  }
fi

if [[ -z "$_sim_id" ]]; then
  echo "!! 未指定有效的模拟器 device id。" >&2
  exit 1
fi

if ((${#SUPABASE_DART_DEFINES[@]} > 0)); then
  echo ">> Supabase: ${SUPABASE_URL}"
fi

_install_simulator_app_without_extension() {
  local device_id="$1"
  local app="$ROOT/build/ios/iphonesimulator/Runner.app"
  local stage
  stage="$(mktemp -d)"
  trap 'rm -rf "$stage"' RETURN
  ditto "$app" "$stage/Runner.app"
  # iOS 26 模拟器安装 Share Extension 会触发 IXErrorDomain/Invalid placeholder attributes
  rm -rf "$stage/Runner.app/PlugIns"
  echo ">> simctl install (without Share Extension) → $device_id"
  xcrun simctl install "$device_id" "$stage/Runner.app"
  echo ">> simctl launch com.nightelf.linkee"
  xcrun simctl launch "$device_id" com.nightelf.linkee
}

echo ">> flutter build ios --simulator --debug ${SUPABASE_DART_DEFINES[*]:-} ${_run_args[*]:-}"
flutter build ios --simulator --debug "${SUPABASE_DART_DEFINES[@]}" ${_run_args[@]+"${_run_args[@]}"}

_install_simulator_app_without_extension "$_sim_id"

echo ">> flutter attach -d $_sim_id"
exec flutter attach -d "$_sim_id" "${SUPABASE_DART_DEFINES[@]}"
