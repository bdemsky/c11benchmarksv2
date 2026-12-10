#!/usr/bin/env python3
"""Mechanical atomics scan of a checked-out source tree.
Usage: scan_tree.py <repo_name> <tree_dir>  -> prints one JSON line.
All regexes are fixed and listed here so the scan is reproducible."""
import json, os, re, sys, collections

SRC_EXT = {'.c', '.cc', '.cpp', '.cxx', '.c++', '.h', '.hh', '.hpp', '.hxx', '.h++', '.inl', '.ipp', '.tcc'}
VENDOR_DIR = re.compile(r'(^|/)(third[_-]?party|3rd[_-]?party|thirdparty|vendor|vendored|external|externals|extern|deps|contrib|subprojects|_deps|node_modules|submodules)(/|$)', re.I)
# single-file copies of well-tested concurrency libs, counted as vendored wherever they live
VENDOR_FILE = re.compile(r'(^|/)(concurrentqueue\.h|blockingconcurrentqueue\.h|lightweightsemaphore\.h|readerwriterqueue\.h|readerwritercircularbuffer\.h|atomicops\.h)$')
EXTRA = os.environ.get('EXTRA_VENDOR')
EXTRA_RE = re.compile(EXTRA) if EXTRA else None
TEST_DIR = re.compile(r'(?i)(^|/)[^/]*(?:test|bench|fuzz)[^/]*/|(?:_test|_tests|_unittest|-test|Test|Tests)\.(?:c|cc|cpp|cxx|h|hpp)$|(^|/)test_[^/]*$')

PATS = {
    # declarations / types
    'std_atomic_decl': r'\bstd::atomic\s*<|\bstd::atomic_(?:bool|int|uint|size_t|flag|llong|ullong|long|ulong|intptr_t|uintptr_t)\b|\batomic\s*<',
    'c11_atomic_decl': r'\b_Atomic\b|\batomic_(?:int|uint|bool|long|ulong|llong|ullong|size_t|intptr_t|uintptr_t|flag)\b',
    # operations
    'member_rmw': r'[.>]\s*(?:compare_exchange_weak|compare_exchange_strong|fetch_add|fetch_sub|fetch_or|fetch_and|fetch_xor|exchange|test_and_set)\s*\(',
    'member_ldst_explicit': r'[.>]\s*(?:load|store)\s*\(\s*[^;]*?memory_order',
    'c11_ops': r'\batomic_(?:load|store|exchange|compare_exchange_weak|compare_exchange_strong|fetch_add|fetch_sub|fetch_or|fetch_and|fetch_xor|flag_test_and_set|flag_clear)(?:_explicit)?\s*\(',
    'gcc_atomic_builtin': r'\b__atomic_[a-z_]+\s*\(',
    'gcc_sync_builtin': r'\b__sync_[a-z_]+\s*\(',
    'msvc_interlocked': r'\bInterlocked[A-Z]\w*\s*\(',
    'fence': r'\b(?:std::)?atomic_thread_fence\s*\(|\b__atomic_thread_fence\s*\(|\b__sync_synchronize\s*\(|\bmfence\b|\bsmp_[rw]?mb\s*\(',
    # memory orders
    'mo_relaxed': r'memory_order_relaxed|memory_order::relaxed|__ATOMIC_RELAXED',
    'mo_consume': r'memory_order_consume|memory_order::consume|__ATOMIC_CONSUME',
    'mo_acquire': r'memory_order_acquire|memory_order::acquire|__ATOMIC_ACQUIRE',
    'mo_release': r'memory_order_release|memory_order::release|__ATOMIC_RELEASE',
    'mo_acq_rel': r'memory_order_acq_rel|memory_order::acq_rel|__ATOMIC_ACQ_REL',
    'mo_seq_cst': r'memory_order_seq_cst|memory_order::seq_cst|__ATOMIC_SEQ_CST',
    # threading
    'mo_wrapper': r'\b[A-Za-z_]*(?:atomic|ATOMIC|Atomic|smp|SMP|barrier|BARRIER|fence|FENCE)[A-Za-z_]*?_?(?:acquire|release|acq_rel|relaxed|ACQUIRE|RELEASE|ACQ_REL|RELAXED|Acquire|Release|Relaxed|AcqRel)\b(?<!memory_order_acquire)(?<!memory_order_release)(?<!memory_order_relaxed)(?<!memory_order_acq_rel)(?<!__ATOMIC_ACQUIRE)(?<!__ATOMIC_RELEASE)(?<!__ATOMIC_RELAXED)(?<!__ATOMIC_ACQ_REL)',
    'weak_barrier': r'\b(?:smp_[rw]mb|pg_read_barrier|pg_write_barrier|[A-Za-z_]*(?:read|write|load|store|acquire|release)_(?:barrier|fence)|[A-Za-z_]*_(?:rmb|wmb))\s*\(',
    'inline_asm_atomic': r'\b(?:__)?asm(?:__)?\s*(?:volatile|__volatile__)?\s*\([^;]*?\b(?:lock\b|xchg|cmpxchg|xadd|mfence|lfence|sfence|dmb|dsb|ldrex|strex|ldaxr|stlxr|ldxr|stxr|sync\b|lwsync)',
    'threads': r'\bpthread_create\s*\(|\bstd::j?thread\b|\bthrd_create\s*\(|\buv_thread_create\s*\(',
    # pattern hints
    'hint_lockfree': r'lock[-_ ]?free|wait[-_ ]?free|\bABA\b|hazard[_ ]?pointer|\bepoch\b|\bRCU\b|\brcu_|seqlock|\bseq_?lock|spin_?lock|work[-_ ]?steal|ring_?buffer|\bSPSC\b|\bMPMC\b|\bMPSC\b',
    'tsan_annot': r'__tsan_|TSAN_|ThreadSanitizer|__has_feature\s*\(\s*thread_sanitizer|ANNOTATE_HAPPENS',
}
LIB_INC = {
    'folly': r'#\s*include\s*[<"]folly/',
    'boost_lockfree': r'#\s*include\s*[<"]boost/lockfree',
    'boost_atomic': r'#\s*include\s*[<"]boost/atomic',
    'concurrencykit': r'#\s*include\s*[<"]ck_',
    'liburcu': r'#\s*include\s*[<"]urcu',
    'tbb': r'#\s*include\s*[<"](?:oneapi/)?tbb/',
    'libcds': r'#\s*include\s*[<"]cds/',
    'moodycamel': r'#\s*include\s*[<"][^">]*(?:concurrentqueue|readerwriterqueue)\.h',
    'abseil_sync': r'#\s*include\s*[<"]absl/synchronization',
    'crossbeam_like_xenium': r'#\s*include\s*[<"]xenium/',
}
CRE = {k: re.compile(v) for k, v in PATS.items()}
LRE = {k: re.compile(v) for k, v in LIB_INC.items()}
OPS = ['member_rmw', 'member_ldst_explicit', 'c11_ops', 'gcc_atomic_builtin', 'gcc_sync_builtin', 'msvc_interlocked', 'fence']
MOS = ['mo_relaxed', 'mo_consume', 'mo_acquire', 'mo_release', 'mo_acq_rel', 'mo_seq_cst']

def strip_comments(s):
    s = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S)
    return re.sub(r'//[^\n]*', ' ', s)

def main():
    name, root = sys.argv[1], sys.argv[2]
    own = collections.Counter(); ownnt = collections.Counter(); ven = collections.Counter(); libs = collections.Counter()
    loc_own = loc_ven = loc_test = nfiles = 0
    perfile = []
    build = set(); has_tests = False
    for dp, dns, fns in os.walk(root):
        dns[:] = [d for d in dns if d != '.git']
        for fn in fns:
            p = os.path.join(dp, fn); rel = os.path.relpath(p, root)
            low = fn.lower()
            if fn == 'CMakeLists.txt': build.add('cmake')
            elif fn == 'meson.build': build.add('meson')
            elif fn in ('configure.ac', 'configure.in'): build.add('autotools')
            elif fn in ('BUILD', 'BUILD.bazel', 'WORKSPACE', 'MODULE.bazel'): build.add('bazel')
            elif fn == 'BUILD.gn': build.add('gn')
            elif fn in ('SConstruct',): build.add('scons')
            elif fn == 'build.zig': build.add('zig')
            elif fn == 'xmake.lua': build.add('xmake')
            elif low.startswith('premake'): build.add('premake')
            elif fn in ('Makefile', 'GNUmakefile', 'Makefile.am'): build.add('make')
            elif low.endswith('.pro'): build.add('qmake')
            elif low.endswith('.vcxproj'): build.add('msvc')
            ext = os.path.splitext(fn)[1].lower()
            if ext not in SRC_EXT: continue
            try:
                if os.path.getsize(p) > 4_000_000: continue  # generated blobs
                raw = open(p, 'r', errors='replace').read()
            except OSError:
                continue
            nfiles += 1
            lines = raw.count('\n')
            vendored = bool(VENDOR_DIR.search(rel) or VENDOR_FILE.search(rel) or (EXTRA_RE and EXTRA_RE.search(rel)))
            istest = bool(TEST_DIR.search(rel))
            if istest: has_tests = True
            for k, r in LRE.items():
                if not vendored and r.search(raw): libs[k] += 1
            s = strip_comments(raw)
            c = {k: len(r.findall(s)) for k, r in CRE.items() if k != 'hint_lockfree'}
            c['hint_lockfree'] = len(CRE['hint_lockfree'].findall(raw))
            tgt = ven if vendored else own
            tgt.update(c)
            if not vendored and not istest: ownnt.update(c)
            if vendored: loc_ven += lines
            else:
                loc_own += lines
                if istest: loc_test += lines
                ops = sum(c[k] for k in OPS); nsc = sum(c[k] for k in MOS[:5]) + c['mo_wrapper']
                if (ops or nsc) and not istest:
                    perfile.append((nsc, ops, rel))
    perfile.sort(reverse=True)
    out = {
        'repo': name, 'files': nfiles, 'loc_own': loc_own, 'loc_vendored': loc_ven, 'loc_test': loc_test,
        'build': sorted(build), 'has_test_dir': has_tests,
        'own': dict(own), 'vendored': dict(ven), 'libs': dict(libs),
        'own_nontest': dict(ownnt),
        'nt_ops': sum(ownnt[k] for k in OPS),
        'nt_sync_mo': sum(ownnt[k] for k in ['mo_acquire','mo_release','mo_acq_rel','mo_consume']),
        'nt_wrapper_mo': ownnt['mo_wrapper'],
        'nt_weak_barrier': ownnt['weak_barrier'],
        'own_ops': sum(own[k] for k in OPS), 'own_nonsc_mo': sum(own[k] for k in MOS[:5]),
        'own_files_with_atomics': len(perfile),
        'top_files': [f'{r}:{n}/{o}' for n, o, r in perfile[:8]],
    }
    print(json.dumps(out))

main()
