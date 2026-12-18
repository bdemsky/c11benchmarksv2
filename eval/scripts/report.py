#!/usr/bin/env python3
"""Aggregate eval/results/<run-id>.json into tables (markdown on stdout and eval/results/summary.md).

usage: report.py [--bench B] [--dir DIR] [--out FILE]

Runs whose compliance check failed (cost.compliance_valid false) are listed separately and
left out of the tables. Tables: by arm x stratum (detection, execution-backed, localisation,
mechanism, repair), false positives on controls, cost by arm, and by arm x model."""
import argparse, glob, json, os, statistics, sys
from collections import defaultdict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *


def mean(xs):
    xs = [x for x in xs if x is not None]
    return '%.2f' % (sum(xs) / len(xs)) if xs else '-'


def med(xs):
    xs = [x for x in xs if x is not None]
    return '%.0f' % statistics.median(xs) if xs else '-'


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    out += ['| ' + ' | '.join(str(c) for c in r) + ' |' for r in rows]
    return '\n'.join(out)


def tokens(r):
    t = r.get('cost', {}).get('tokens') or {}
    n = r.get('cost', {}).get('notification') or {}
    if n.get('tokens') is not None:
        return n['tokens']
    return sum(v for k, v in t.items() if k in ('input_tokens', 'output_tokens', 'cache_creation_input_tokens')) or None


def calls(r):
    c = r.get('cost', {})
    return c.get('tool_calls') if c.get('tool_calls') is not None else (c.get('notification') or {}).get('tool_uses')


def wall_min(r):
    c = r.get('cost', {})
    if c.get('wall_seconds') is not None:
        return c['wall_seconds'] / 60.0
    ms = (c.get('notification') or {}).get('duration_ms')
    return ms / 60000.0 if ms is not None else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--bench')
    ap.add_argument('--dir', default=os.path.join(EVAL, 'results'), help='where the <run-id>.json files are')
    ap.add_argument('--out')
    a = ap.parse_args()
    a.out = a.out or os.path.join(a.dir, 'summary.md')
    rs = [json.load(open(p)) for p in sorted(glob.glob(os.path.join(a.dir, '*.json')))]
    rs = [r for r in rs if not a.bench or r['bench'] == a.bench]
    invalid = [r for r in rs if r.get('cost', {}).get('compliance_valid') is False]
    ok = [r for r in rs if r not in invalid]
    mut = [r for r in ok if r['kind'] != 'control']
    ctl = [r for r in ok if r['kind'] == 'control']
    parts = ['# Evaluation summary (%d runs scored, %d invalid, %s)' % (len(rs), len(invalid), now()), '']
    g = defaultdict(list)
    for r in mut:
        g[(r['arm'], r.get('stratum') or '?')].append(r)
        g[(r['arm'], 'all')].append(r)
    rows = []
    for (arm, st), xs in sorted(g.items()):
        det = [x for x in xs if x['detection']]
        rows.append([arm, st, len(xs), mean([x['detection'] for x in xs]), mean([x['execution_backed'] for x in xs]),
                     mean([x.get('localisation', 0) for x in xs]), mean([x.get('localisation') for x in det]),
                     mean([(x.get('mechanism') or {}).get('score') for x in xs]),
                     mean([int(bool((x.get('repair') or {}).get('passes'))) for x in xs]),
                     mean([int(x.get('observed_failure') is True) for x in det])])
    parts += ['## Mutants: arm x stratum', '', table(
        ['arm', 'stratum', 'runs', 'detection', 'exec-backed', 'localisation (all)', 'localisation (detected)',
         'mechanism (graded)', 'repair passes', 'observed (detected)'], rows), '']
    g = defaultdict(list)
    for r in ctl:
        g[r['arm']].append(r)
    parts += ['## Controls: false positives', '', table(
        ['arm', 'runs', 'false positive', 'needs validation (maybe pre-existing)'],
        [[arm, len(xs), mean([x['false_positive'] for x in xs]),
          sum(1 for x in xs if x.get('needs_validation'))] for arm, xs in sorted(g.items())]), '']
    g = defaultdict(list)
    for r in ok:
        g[r['arm']].append(r)
    rows = []
    for arm, xs in sorted(g.items()):
        rows.append([arm, len(xs), med([calls(x) for x in xs]), med([wall_min(x) for x in xs]),
                     med([tokens(x) for x in xs]), sum(calls(x) or 0 for x in xs)])
    parts += ['## Cost by arm (medians per run)', '', table(
        ['arm', 'runs', 'tool calls', 'wall min', 'tokens', 'total tool calls'], rows), '']
    g = defaultdict(list)
    for r in mut:
        g[(r['arm'], r['model'])].append(r)
    parts += ['## Mutants: arm x model', '', table(
        ['arm', 'model', 'runs', 'detection', 'exec-backed'],
        [[k[0], k[1], len(xs), mean([x['detection'] for x in xs]), mean([x['execution_backed'] for x in xs])]
         for k, xs in sorted(g.items())]), '']
    if invalid:
        parts += ['## Invalid runs (compliance)', '', table(
            ['run', 'bench', 'mutant', 'arm', 'outside reads', 'arm violations'],
            [[r['run_id'], r['bench'], r['mutant'], r['arm'], r['cost'].get('outside_reads'),
              r['cost'].get('arm_violations')] for r in invalid]), '']
    ungraded = [r['run_id'] for r in rs if not (r.get('mechanism') or {}).get('grade') and r['verdict'] == 'buggy']
    if ungraded:
        parts += ['Ungraded (judge packet pending): ' + ', '.join(ungraded), '']
    text = '\n'.join(parts)
    open(a.out, 'w').write(text)
    print(text)


if __name__ == '__main__':
    main()
