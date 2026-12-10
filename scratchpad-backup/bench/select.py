#!/usr/bin/env python3
"""Apply stage B codes + stage C stratified selection; writes meta/decisions.tsv.
usage: select.py <bench_dir> [T] [per_stratum] [L_threshold]"""
import csv, sys
B = sys.argv[1]
T = int(sys.argv[2]) if len(sys.argv) > 2 else 20
K = int(sys.argv[3]) if len(sys.argv) > 3 else 10
LT = int(sys.argv[4]) if len(sys.argv) > 4 else 500000
codes = {}
for l in open(f'{B}/meta/codes.tsv'):
    r, c, n = l.rstrip('\n').split('\t', 2)
    codes[r] = (c, n)
rows = [r for r in csv.DictReader(open(f'{B}/cand.csv')) if r['S'] not in ('',) and int(r['S']) >= T]
rows.sort(key=lambda r: (-int(r['S']), -int(r['stars'])))
uncoded = [r['repo'] for r in rows if r['repo'] not in codes]
cnt = {'L': 0, 'M': 0}; res = {'L': 0, 'M': 0}; out = []
for r in rows:
    c, n = codes.get(r['repo'], ('UNCODED', ''))
    if c == 'E':
        st = 'L' if int(r['loc_own']) >= LT else 'M'
        if cnt[st] < K:
            cnt[st] += 1; d = f'SELECTED {st}{cnt[st]}'
        else:
            res[st] += 1; d = f'RESERVE {st}{res[st]}'
        out.append((r['repo'], d, '', n.split(';')[0], 'large' if st == 'L' else 'medium', n))
    elif c == 'CTRL':
        out.append((r['repo'], 'CONTROL POOL', 'CTRL', n, '', n))
    else:
        out.append((r['repo'], 'EXCLUDED', c, '', '', n))
if len(sys.argv) <= 2:
    with open(f'{B}/meta/decisions.tsv', 'w') as f:
        f.write('# repo\tdecision\tcode\tdomain\ttier\tnotes\n')
        for o in out:
            f.write('\t'.join(o) + '\n')
sel = [o for o in out if o[1].startswith('SELECTED')]
print('T', T, 'stage1', len(rows), 'eligible', sum(1 for o in out if o[1].startswith(('SELECTED', 'RESERVE'))), 'uncoded', uncoded)
for o in sel:
    print(o[1], o[0])
