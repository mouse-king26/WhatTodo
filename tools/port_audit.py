#!/usr/bin/env python3
"""移植审计：v1 文件 vs v2 文件 token 级对比。

用途：v2 的「直接抄」文件是先 read v1 原文、再 write 进新工程的，
中间隔着一次模型转写，可能引入无声漂移（丢行/改名/换惯用法）。
本脚本剥掉注释和空白后按 token 序列 diff，输出一致率和所有非等价
改动，用来证明「抄得准」或暴露漂移。

用法：python tools/port_audit.py <v1路径> <v2路径>
"""
import difflib
import re
import sys


def tokens(path: str) -> list[str]:
    s = open(path, encoding='utf-8').read()
    s = re.sub(r'//[^\n]*', '', s)  # 行注释（本工程无块注释代码）
    return re.findall(r'[\w\u4e00-\u9fff]+|[^\s\w]', s)


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    a, b = tokens(sys.argv[1]), tokens(sys.argv[2])
    sm = difflib.SequenceMatcher(a=a, b=b, autojunk=False)
    same = sum(t.size for t in sm.get_matching_blocks())
    print(f'{sys.argv[2]}: token 一致率 {same / max(len(a), len(b)) * 100:.2f}%'
          f'  (v1 {len(a)} / v2 {len(b)})')
    drift = 0
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == 'equal':
            continue
        # dart format 的尾逗号增删不算漂移
        if a[i1:i2] == [','] or b[j1:j2] == [',']:
            continue
        drift += 1
        print(f'  {op}: v1 {a[i1:i2]} -> v2 {b[j1:j2]}')
    print('无语义漂移 ✓' if drift == 0 else f'共 {drift} 处需要人工确认')


if __name__ == '__main__':
    main()
