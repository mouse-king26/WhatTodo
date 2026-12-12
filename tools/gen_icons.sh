#!/bin/bash
# 启动图标资源生成：design/logo/03-stack-check.svg → Android mipmap PNG + Play 商店 512 图标
#
# 只负责旧版(PNG)图标与商店图标；Android 8+ 的自适应图标是矢量资源
# （res/drawable/ic_launcher_foreground.xml / ic_launcher_monochrome.xml），
# 改几何时要和主稿一起改。
#
# 依赖：Edge 或 Chrome（无头渲染 SVG）+ python Pillow（缩放）。
# 用法：tools/gen_icons.sh   （换渲染器：EDGE=/path/to/chrome tools/gen_icons.sh）
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/design/logo/03-stack-check.svg"
TMP="$ROOT/test-artifacts/icons-tmp"
RES="$ROOT/app/android/app/src/main/res"
EDGE="${EDGE:-/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe}"

[ -f "$SRC" ] || { echo "找不到主稿: $SRC"; exit 1; }
[ -x "$EDGE" ] || { echo "找不到渲染器: $EDGE（用 EDGE=... 指定 Chrome/Edge）"; exit 1; }
mkdir -p "$TMP"

# ---- 1. 派生两种底色的 SVG：方底（旧版图标）/ 圆底（ic_launcher_round）----
python - "$SRC" "$TMP" <<'PY'
import pathlib, sys
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
svg = src.read_text(encoding='utf-8')
bg = '<rect width="512" height="512" rx="112" fill="#5FB49C"/>'
if bg not in svg:
    sys.exit(f'主稿背景行变了，先更新本脚本的 bg 常量: {bg}')
(out / 'square.svg').write_text(
    svg.replace(bg, '<rect width="512" height="512" fill="#5FB49C"/>'), encoding='utf-8')
(out / 'circle.svg').write_text(
    svg.replace(bg, '<circle cx="256" cy="256" r="256" fill="#5FB49C"/>'), encoding='utf-8')
print('派生 SVG: square.svg / circle.svg')
PY

# ---- 2. 无头浏览器渲染成 512×512 PNG ----
render() { # $1=svg 名 $2=输出 png
  "$EDGE" --headless=new --disable-gpu --hide-scrollbars \
    --force-device-scale-factor=1 --window-size=512,512 \
    --screenshot="$(cygpath -w "$2")" "file:///$(cygpath -m "$1")" >/dev/null 2>&1
  [ -f "$2" ] || { echo "渲染失败: $1"; exit 1; }
}
render "$TMP/square.svg" "$TMP/square.png"
render "$TMP/circle.svg" "$TMP/circle.png"

# ---- 3. 缩放写进 mipmap-*dpi + 商店图标 ----
python - "$TMP" "$RES" "$ROOT/test-artifacts/play-icon-512.png" <<'PY'
import sys
from pathlib import Path
from PIL import Image

tmp, res, play = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
SIZES = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
square = Image.open(tmp / 'square.png').convert('RGBA')
circle = Image.open(tmp / 'circle.png').convert('RGBA')
assert square.size == (512, 512), square.size
assert circle.size == (512, 512), circle.size

for dpi, px in SIZES.items():
    d = res / f'mipmap-{dpi}'
    d.mkdir(parents=True, exist_ok=True)
    square.resize((px, px), Image.LANCZOS).save(d / 'ic_launcher.png', optimize=True)
    circle.resize((px, px), Image.LANCZOS).save(d / 'ic_launcher_round.png', optimize=True)

square.save(play, optimize=True)
print('写出:', ', '.join(f'mipmap-{d}/{px}px' for d, px in SIZES.items()))
print('商店图标:', play)
PY

rm -rf "$TMP"
echo "完成。"
