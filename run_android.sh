#!/bin/sh
# 链记 — 运行到 Android 真机
ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/source/src"

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export JAVA_HOME="${JAVA_HOME:-$HOME/.local/jdk-17/Contents/Home}"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/tools:$PATH"

cd "$ROOT" || exit 1
bash "$ROOT/source/src/tool/gradle-prefetch.sh" || exit 1
cd "$SRC" || exit 1

echo ">> 检查 adb 设备..."
adb start-server >/dev/null 2>&1
adb devices -l

DEVICE_ID=""
if [ -n "${1:-}" ]; then
  DEVICE_ID="$1"
  shift
fi

if [ -z "$DEVICE_ID" ]; then
  # 取第一台已授权的真机（状态为 device）
  DEVICE_ID=$(adb devices | awk 'NR>1 && $2=="device" && $1 !~ /emulator/ {print $1; exit}')
fi

if [ -z "$DEVICE_ID" ]; then
  echo ""
  echo "未检测到已授权的 Android 真机。请按下面步骤操作后重试："
  echo "  1. 手机：设置 → 关于手机 → 连续点「版本号」7 次，开启开发者模式"
  echo "  2. 设置 → 系统/其他设置 → 开发者选项 → 打开「USB 调试」"
  echo "  3. Realme/ColorOS：同时打开「USB 调试（安全设置）」"
  echo "  4. 数据线插紧，USB 模式选「文件传输 / MTP」"
  echo "  5. 手机弹出「允许 USB 调试？」→ 勾选始终允许 → 确定"
  echo "  6. 再运行: ./run_android.sh"
  echo ""
  echo "当前 adb 列表："
  adb devices -l
  exit 1
fi

echo ">> 使用设备: $DEVICE_ID"
flutter pub get
flutter run -d "$DEVICE_ID" "$@"
