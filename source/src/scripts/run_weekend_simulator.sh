#!/usr/bin/env bash
# 仅在一次性副本中使用模拟器 OCR 占位实现。保留分享扩展与 WidgetKit。
set -euo pipefail

usage() {
  cat <<'HELP'
用法
  scripts/run_weekend_simulator.sh --build-only [Flutter 参数]
  scripts/run_weekend_simulator.sh [-d 模拟器UDID或名称] [--dart-define=KEY=VALUE ...]
  scripts/run_weekend_simulator.sh --test [-d 模拟器UDID或名称]

只构建时输出包含两个扩展的 Runner.app 临时路径，不安装、不启动应用。
调试时只允许已启动的 iOS 模拟器。若同时有多台，请用 -d 指定。
调试在临时副本中运行，修改仓库源码后需重新运行本脚本。模拟器模式不支持 OCR。
--test 在空库测试模拟器上验证启动、三轮示例抽卡、成单与只读预览。
HELP
}

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
build_only=false
test_flow=false
device=''
args=()
while (($#)); do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --build-only) build_only=true ;;
    --test) test_flow=true ;;
    -d|--device-id)
      [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
      device="$2"
      shift ;;
    --device-id=*) device="${1#*=}" ;;
    --release|--profile|--no-simulator|-d?*)
      echo '本脚本仅支持 iOS 模拟器调试，请使用 -d 指定模拟器。' >&2
      exit 2 ;;
    *) args+=("$1") ;;
  esac
  shift
done

if [[ "$build_only" == false ]]; then
  device="$(python3 - "$device" <<'PY'
import json, subprocess, sys
wanted = sys.argv[1]
devices = json.loads(subprocess.check_output(
    ['xcrun', 'simctl', 'list', 'devices', 'booted', '--json']))['devices']
matches = [d['udid'] for runtime, group in devices.items() if '.iOS-' in runtime
           for d in group if d['state'] == 'Booted'
           and (not wanted or wanted in (d['name'], d['udid']))]
if len(matches) != 1:
    sys.exit('请先启动一台 iOS 模拟器，再用 -d 指定唯一的名称或 UDID。')
print(matches[0])
PY
)"
fi

stage="$(mktemp -d /tmp/lianji-sim.XXXXXX)"
trap 'rm -rf -- "$stage"' EXIT
rsync -a --exclude='build/' --exclude='.dart_tool/' --exclude='Pods/' \
  --exclude='.symlinks/' --exclude='.git/' --exclude='.env*' \
  --exclude='.flutter-plugins*' --exclude='coverage/' --exclude='xcuserdata/' \
  --exclude='Generated.xcconfig' --exclude='flutter_export_environment.sh' \
  "$root/" "$stage/"
cd "$stage"
# ML Kit 缺少 arm64 模拟器二进制，仅修改副本。不要载入仓库里的服务密钥。
sed -i '' '/^[[:space:]]*google_mlkit_text_recognition:/d' pubspec.yaml
cp lib/core/services/image_ocr_service.simulator.dart lib/core/services/image_ocr_service.dart
flutter pub get
# 兼容 macOS 自带的 Bash 3.2 与 set -u 下的空数组。
set -- ${args[@]+"${args[@]}"}
if [[ "$build_only" == true ]]; then
  flutter build ios --simulator --debug --no-pub "$@"
  app=build/ios/iphonesimulator/Runner.app
  for extension in LianjiShareExtension WeekendWidget; do
    [[ -x "$app/PlugIns/$extension.appex/$extension" ]] || {
      echo "构建产物缺少 $extension 扩展。" >&2
      exit 1
    }
  done
  out="$(mktemp -d /tmp/lianji-app.XXXXXX)"
  mv "$app" "$out/Runner.app"
  printf '已构建含分享和小组件扩展的应用 %s/Runner.app\n' "$out"
elif [[ "$test_flow" == true ]]; then
  flutter drive --no-pub --driver=test_driver/integration_test.dart \
    --target=integration_test/weekend_test.dart -d "$device" "$@"
else
  flutter run --debug --no-pub -d "$device" "$@"
fi
