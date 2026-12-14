#!/bin/bash
# WhatTodo-v2 装机脚本（Git Bash）：build → install → 启动
#
# 用法：
#   tools/deploy.sh                # debug 包（默认，带调试日志，方便 logcat）
#   tools/deploy.sh release        # release 包（动画/手势观感请用这个，debug 会掉帧）
#   tools/deploy.sh release -n     # 不重新 build，只装现有 APK（改了代码别用）
#   tools/deploy.sh -u             # 先卸载再装（清空 App 数据；签名冲突时用）
#   tools/deploy.sh -s <serial>    # 多设备时指定 adb 设备序列号
#
# 覆盖安装不清数据；不想清库就别带 -u。
set -e

# adb 优先用 PATH 里的；没有则退回 Android SDK 默认路径
ADB="${ADB:-$(command -v adb || echo /d/Android/Sdk/platform-tools/adb.exe)}"
PKG=dev.whattodo.app
ACTIVITY=.MainActivity
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/app"

MODE=debug
UNINSTALL=0
BUILD=1
SERIAL=""
while [ $# -gt 0 ]; do
  case "$1" in
    debug|release|profile) MODE="$1" ;;
    -u|--uninstall) UNINSTALL=1 ;;
    -n|--no-build) BUILD=0 ;;
    -s|--serial) shift; SERIAL="$1" ;;
    -h|--help) sed -n '2,11p' "$SELF" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "未知参数: $1"; exit 1 ;;
  esac
  shift
done

ADC=("$ADB")
if [ -n "$SERIAL" ]; then ADC+=(-s "$SERIAL"); fi

# ---- 0. 环境检查 ----
if [ ! -x "$ADB" ]; then
  echo "找不到 adb: $ADB（可用 ADB=/path/to/adb 指定）"; exit 1
fi
if ! "${ADC[@]}" devices | awk 'NR>1 && $2=="device"' | grep -q .; then
  echo "没有已授权设备。插好 USB、手机上点「允许调试」后重试："
  "${ADC[@]}" devices -l
  exit 1
fi

# ---- 1. 构建 ----
if [ "$BUILD" = "1" ]; then
  # LLM API Key 不入库：根目录被 gitignore 的 API_Key 存在时编译期注入
  DEFINES=()
  if [ -f "$ROOT/API_Key" ]; then
    DEFINES+=(--dart-define=LLM_API_KEY="$(tr -d '\r\n' < "$ROOT/API_Key")")
    echo "==> 注入 API_Key"
  fi
  echo "==> flutter build apk --$MODE"
  flutter build apk "--$MODE" "${DEFINES[@]}"
fi

APK="build/app/outputs/flutter-apk/app-$MODE.apk"
if [ ! -f "$APK" ]; then
  echo "找不到 $APK（去掉 -n 重新构建）"; exit 1
fi
echo "==> APK: $APK ($(du -h "$APK" | cut -f1))"

# ---- 2. 安装 ----
if [ "$UNINSTALL" = "1" ]; then
  echo "==> 卸载旧版（App 数据会清空）"
  "${ADC[@]}" uninstall "$PKG" >/dev/null 2>&1 || true
fi

echo "==> 安装"
# 必须带 --user 0：不带时 adb 走 INSTALL_ALL_USERS，设备上的工作资料/「双应用」分身
# 会被一起装上一份，桌面多出一个图标。
if ! "${ADC[@]}" install -r --user 0 "$APK"; then
  echo
  echo "安装失败。常见原因：签名不一致（debug/release 混装）→ tools/deploy.sh -u 卸载重装"
  exit 1
fi

# ---- 3. 启动 ----
echo "==> 启动"
"${ADC[@]}" shell am force-stop "$PKG"
"${ADC[@]}" shell am start -n "$PKG/$ACTIVITY" >/dev/null

VER="$("${ADC[@]}" shell dumpsys package "$PKG" | grep -m1 versionName | tr -d '\r' | sed 's/.*versionName=//')"
echo
echo "装好了：$PKG $VER（$MODE）"
[ -n "$SERIAL" ] && echo "（设备 $SERIAL）"
echo "看日志： adb logcat -s flutter"
echo "看库：   export MSYS_NO_PATHCONV=1 && adb exec-out run-as $PKG cat app_flutter/whattodo.sqlite > /tmp/db.sqlite"
