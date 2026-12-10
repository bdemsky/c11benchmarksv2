#!/usr/bin/env python3
"""Per-file / per-function atomics detail for one extracted tree.
usage: detail.py repo tree [extra_vendor_regex] -> JSON line"""
import json, os, re, subprocess, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
repo, root = sys.argv[1], sys.argv[2]
extra = re.compile(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] else None
VENDOR_DIR = re.compile(r'(^|/)(third[_-]?party|3rd[_-]?party|thirdparty|vendor|vendored|external|externals|extern|deps|contrib|subprojects|_deps|node_modules|submodules)(/|$)', re.I)
TEST_DIR = re.compile(r'(?i)(^|/)[^/]*(?:test|bench|fuzz)[^/]*/|(?:_test|_tests|_unittest|-test|Test|Tests)\.(?:c|cc|cpp|cxx|h|hpp)$|(^|/)test_[^/]*$')
TESTFILE = re.compile(r'(_test|_unittest|Test|_tests|-test)\.(c|cc|cpp|cxx)$')
SRC = ('.c', '.cc', '.cpp', '.cxx', '.h', '.hh', '.hpp', '.hxx', '.inl', '.ipp')
SYNC = re.compile(r'memory_order_(?:acquire|release|acq_rel|consume)|memory_order::(?:acquire|release|acq_rel|consume)|__ATOMIC_(?:ACQUIRE|RELEASE|ACQ_REL|CONSUME)'
                  r'|\b(?:smp_[rw]mb|pg_read_barrier|pg_write_barrier|[A-Za-z_]*(?:read|write|load|store|acquire|release)_(?:barrier|fence)|[A-Za-z_]*_(?:rmb|wmb))\s*\('
                  r'|\b[A-Za-z_]*(?:atomic|ATOMIC|Atomic|smp|barrier|fence)[A-Za-z_]*?_?(?:acquire|release|acq_rel|ACQUIRE|RELEASE|ACQ_REL|Acquire|Release)\b')
RLX = re.compile(r'memory_order_relaxed|memory_order::relaxed|__ATOMIC_RELAXED|\b[A-Za-z_]*(?:atomic|ATOMIC)[A-Za-z_]*_?(?:relaxed|RELAXED)\b')
SC = re.compile(r'memory_order_seq_cst|memory_order::seq_cst|__ATOMIC_SEQ_CST')
OPS = re.compile(r'[.>]\s*(?:compare_exchange_weak|compare_exchange_strong|fetch_add|fetch_sub|fetch_or|fetch_and|fetch_xor|exchange|test_and_set|load|store)\s*\(|\batomic_\w+\s*\(|\b__atomic_\w+\s*\(|\b__sync_\w+\s*\(|atomic_thread_fence')
HINTS = {
    'lock-free queue/ring': r'(?i)\b(?:mpsc|spsc|mpmc|ring_?buffer|ringbuf|lock_?free_?queue|circular_?buffer|fifo)\b',
    'spinlock': r'(?i)spin_?lock|spinlock|\bspin\b',
    'seqlock/version': r'(?i)seq_?lock|seqcount|\bversion\b.*atomic',
    'refcount': r'(?i)ref_?count|refcnt|add_?ref|\brelease_?ref|use_count',
    'RCU/epoch/hazard': r'(?i)\brcu\b|rcu_|epoch|hazard',
    'work stealing': r'(?i)work_?steal|steal\(',
    'double-checked init/once': r'(?i)call_once|double[- ]checked|once_flag|\bonce\b',
    'rw-lock': r'(?i)rw_?lock|shared_mutex|read_?lock',
    'futex/parking': r'(?i)futex|parking|park\(',
}
HRE = {k: re.compile(v) for k, v in HINTS.items()}

per = []
for dp, dns, fns in os.walk(root):
    for fn in fns:
        if not fn.endswith(SRC):
            continue
        p = os.path.join(dp, fn); rel = os.path.relpath(p, root).split('/', 1)[-1]
        if VENDOR_DIR.search(rel) or (extra and extra.search(rel)) or TEST_DIR.search(rel) or TESTFILE.search(fn):
            continue
        try:
            s = open(p, errors='replace').read()
        except OSError:
            continue
        s2 = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S); s2 = re.sub(r'//[^\n]*', ' ', s2)
        ns, nr, nsc, no = len(SYNC.findall(s2)), len(RLX.findall(s2)), len(SC.findall(s2)), len(OPS.findall(s2))
        if ns:
            per.append((ns, nr, nsc, no, rel, p))
per.sort(reverse=True)
files = []
for ns, nr, nsc, no, rel, p in per[:6]:
    funcs = []
    try:
        FDEF = re.compile(r'^\s{0,4}(?:template\s*<[^>]*>\s*)?(?:[\w:<>,\*&~]+\s+)*?[\*&]*([A-Za-z_][\w]*(?:::[~A-Za-z_][\w]*)*)\s*\([^;{}]*\)?\s*(?:const|noexcept|override|final|\s)*(?:->\s*[\w:<>\*&]+\s*)?(?:\{.*)?$')
        BAD = {'if','for','while','switch','return','sizeof','catch','else','do','case','defined','static_assert','decltype','alignof'}
        lines = open(p, errors='replace').read().split('\n')
        c = collections.Counter(); cur = None
        for i, l in enumerate(lines, 1):
            m = FDEF.match(l)
            if m and m.group(1).split('::')[-1] not in BAD and not l.rstrip().endswith(';') and '(' in l and not l.lstrip().startswith(('#', '//', '*', 'return')):
                cur = m.group(1)
            if SYNC.search(l) and cur:
                c[cur] += 1
        funcs = [f'{n}({k})' for n, k in c.most_common(5)]
    except Exception as e:
        funcs = [f'func-error:{e}']
    txt = open(p, errors='replace').read()
    hints = [k for k, r in HRE.items() if r.search(txt)]
    files.append(dict(file=rel, sync=ns, relaxed=nr, seq_cst=nsc, ops=no, funcs=funcs, hints=hints))
tot = [sum(x[i] for x in per) for i in range(4)]
print(json.dumps(dict(repo=repo, files_with_sync=len(per), sync=tot[0], relaxed_in_those=tot[1], files=files)))
