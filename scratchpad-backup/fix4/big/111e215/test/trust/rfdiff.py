#!/usr/bin/env python3
"""Diff the executions of GenMC and C11Tester -g on one program by the values
their atomic reads return, per thread.

usage: rfdiff.py GENMC_OUTPUT C11_OUTPUT
  GENMC_OUTPUT: genmc --print-exec-graphs output
  C11_OUTPUT:   C11TESTER='-g -v2' output (prints every complete graph)
Threads are matched by creation order; the main thread is thread 0 in both.
"""
import re
import sys
from collections import defaultdict


def genmc_execs(text):
    execs = []
    cur = None
    tid = None
    for line in text.splitlines():
        if line.startswith('<-1, 0>'):
            if cur is not None:
                execs.append(cur)
            cur = defaultdict(list)
            tid = 0
            continue
        m = re.match(r'<\d+, (\d+)>', line)
        if m and cur is not None:
            tid = int(m.group(1))
            continue
        if line.startswith('Coherence') or line.startswith('Warning') or line.startswith('***'):
            if cur is not None:
                execs.append(cur)
                cur = None
            continue
        m = re.match(r'\s*\(\d+, \d+\): (\w+) \(([^,]*), (-?\d+)\) \[', line)
        if m and cur is not None:
            kind = m.group(1)
            if 'R' in kind and not kind.startswith('Rna') and not kind.startswith('W'):
                cur[tid].append(int(m.group(3)))
    if cur is not None:
        execs.append(cur)
    return execs


def c11_execs(text):
    execs = []
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        if lines[i].startswith('TruSt graph'):
            evs = []
            i += 1
            while i < len(lines) and lines[i].startswith('  #'):
                evs.append(lines[i])
                i += 1
            val = {}
            reads = []
            for e in evs:
                m = re.match(r'\s*#(\d+) T(\d+)\.(-?\d+) (\S+) loc=\S+ (rf=#(\d+)|val=(-?\d+))', e)
                if not m:
                    continue
                st, t, idx, kind = int(m.group(1)), int(m.group(2)), int(m.group(3)), m.group(4)
                if m.group(7) is not None:
                    val[st] = int(m.group(7))
                else:
                    reads.append((t, idx, kind, int(m.group(6))))
            cur = defaultdict(list)
            cur['raw'] = evs
            for t, idx, kind, rf in sorted(reads, key=lambda r: (r[0], r[1])):
                # T0 is the initializer, T1 main
                cur[t - 1].append(val.get(rf, '?'))
            execs.append(cur)
        else:
            i += 1
    return execs


def sig(e, ptrs):
    return tuple((t, tuple(ptrs.get(x, x) for x in v)) for t, v in sorted((k, x) for k, x in e.items() if k != 'raw')
                 if v)


def ptr_names(execs, desc):
    """Pointers (values >= 2^32) become P0, P1, ... by rank, so that the
    tools' address layouts compare (--c11-ptr-desc: C11Tester's thread stacks
    are allocated downwards, GenMC's upwards)."""
    vals = sorted({x for e in execs for t, v in e.items() if t != 'raw' for x in v
                   if isinstance(x, int) and x >= 1 << 32}, reverse=desc)
    return {x: 'P%d' % i for i, x in enumerate(vals)}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    ge = genmc_execs(open(args[0]).read())
    ce = c11_execs(open(args[1]).read())
    gp = ptr_names(ge, False)
    cp = ptr_names(ce, '--c11-ptr-desc' in sys.argv)
    g = {sig(e, gp) for e in ge}
    c = {sig(e, cp) for e in ce}
    print('genmc: %d distinct, c11: %d distinct' % (len(g), len(c)))
    for name, a, b in (('only in GenMC', g, c), ('only in C11Tester', c, g)):
        diff = sorted(a - b, key=str)
        print('%s: %d' % (name, len(diff)))
        for s in diff:
            print('  ' + '  '.join('T%d:%s' % (t, list(v)) for t, v in s))
            if '--raw' in sys.argv and name == 'only in C11Tester':
                for e in ce:
                    if sig(e, cp) == s:
                        print('\n'.join('      ' + l for l in e['raw']))
                        break


if __name__ == '__main__':
    main()
