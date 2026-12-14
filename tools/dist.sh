#!/bin/bash
# WhatTodo-v2 发行打包脚本（Git Bash）：release 构建 → 硬校验 → 输出 dist/
#
# 用法：
#   tools/dist.sh          # 构建并校验，产物 dist/WhatTodo-v<VERSION>.apk
#
# 硬校验（任一失败不产出）：
#   1. VERSION 与 pubspec.yaml 的 versionName 一致
#   2. APK 签名证书 = app/android/whattodo-release.jks（非 debug 签名）
#   3. APK 内不含根目录 API_Key 的内容（发行包不带 LLM key）
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
VER="$(tr -d '\r\n' < VERSION)"
PUBVER="$(grep -m1 '^version:' app/pubspec.yaml | sed 's/^version: *//; s/+.*//')"
if [ "$VER" != "$PUBVER" ]; then
  echo "✗ VERSION ($VER) 与 app/pubspec.yaml ($PUBVER) 不一致"; exit 1
fi

if [ ! -f app/android/key.properties ] || [ ! -f app/android/whattodo-release.jks ]; then
  echo "✗ 缺少正式签名：app/android/key.properties / whattodo-release.jks"; exit 1
fi

echo "==> flutter build apk --release（v$VER）"
cd "$ROOT/app"
flutter build apk --release
cd "$ROOT"

APK="app/build/app/outputs/flutter-apk/app-release.apk"
if [ ! -f "$APK" ]; then echo "✗ 找不到 $APK"; exit 1; fi

# ---- 1. 签名校验 ----
BT="$(ls -d "${ANDROID_HOME:-/d/Android/Sdk}"/build-tools/*/ 2>/dev/null | sort -V | tail -1)"
if [ -z "$BT" ]; then echo "✗ 找不到 build-tools（apksigner）"; exit 1; fi
"${BT}apksigner.bat" verify --print-certs "$APK" > /tmp/wt_apksigner.txt 2>&1 || {
  echo "✗ apksigner 校验失败"; cat /tmp/wt_apksigner.txt; exit 1; }
APK_SHA="$(grep -m1 'certificate SHA-256 digest:' /tmp/wt_apksigner.txt | sed 's/.*digest: *//' | tr -d '\r' )"
KEY_SHA="$(keytool -list -v -keystore app/android/whattodo-release.jks \
  -storepass "$(grep '^storePassword=' app/android/key.properties | cut -d= -f2-)" \
  2>/dev/null | grep -m1 'SHA256:' | sed 's/.*SHA256: *//' | tr -d ': \r' | tr 'A-F' 'a-f')"
if [ -z "$APK_SHA" ] || [ "$APK_SHA" != "$KEY_SHA" ]; then
  echo "✗ APK 签名证书与 whattodo-release.jks 不一致（$APK_SHA ≠ $KEY_SHA）"; exit 1
fi
echo "==> 签名 OK：$APK_SHA"

# ---- 2. 不带 LLM key ----
if [ -f API_Key ]; then
  K="$(tr -d '\r\n' < API_Key)"
  if [ -n "$K" ] && unzip -p "$APK" | grep -aF -q -- "$K"; then
    echo "✗ APK 内发现 API_Key 内容，发行包不得带 LLM key"; exit 1
  fi
fi
echo "==> 无 LLM key OK"

# ---- 3. 输出 ----
mkdir -p dist
OUT="dist/WhatTodo-v$VER.apk"
cp "$APK" "$OUT"
echo
echo "发行包：$OUT ($(du -h "$OUT" | cut -f1))"
echo "SHA-256：$(sha256sum "$OUT" | cut -d' ' -f1)"
