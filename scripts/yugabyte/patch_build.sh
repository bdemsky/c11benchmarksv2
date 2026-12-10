#!/bin/bash
# Build-system-only patch: the image has no gettext (msgfmt), so configure
# PostgreSQL without NLS (build_postgres.py only skips NLS on Ubuntu 22/23).
set -e
cd /home/bdemsky/mc/benchmarks/src/yugabyte
git checkout -- python/yugabyte/build_postgres.py src/postgres/src/interfaces/libpq/libpq_check.pl CMakeLists.txt src/yb/gutil/atomicops-internals-x86.h
sed -i "s/        if (not re.search(r'ubuntu2\[23\]\\\\.04', local_sys_conf().short_os_name_and_version()) or\$/        if (False or/" python/yugabyte/build_postgres.py
# The image's glibc 2.43 (C23 const-preserving strchr etc.) trips PG's -Werror
# (guc.c:6177 discards-qualifiers): keep -Wall, drop -Werror for the PG make step.
sed -i "s/^                '-Werror',\$/                '-Wno-error',/" python/yugabyte/build_postgres.py
# libpq_check.pl rejects any undefined symbol containing 'exit'; CDSPass adds
# cds_func_exit (function-exit hook). Excluded like __tsan_func_exit already is.
sed -i 's|^\tnext if /__tsan_func_exit/;|\tnext if /__tsan_func_exit/;\n\tnext if /cds_func_exit/;|' src/postgres/src/interfaces/libpq/libpq_check.pl
# With tcmalloc disabled (--no-tcmalloc, needed for C11Tester), YB links shared libs
# with --no-undefined, and several libs (yb_pggate_util ...) do not list all their
# deps. Use the same policy as the default tcmalloc build: allow undefined symbols
# in shared libs, check executables.
python3 - <<'PY'
p='CMakeLists.txt'; s=open(p).read()
a='''          "(tcmalloc is disabled and build type is ${YB_BUILD_TYPE})")
  ADD_LINKER_FLAGS("-Wl,--no-undefined -Wl,--no-allow-shlib-undefined")'''
assert a in s
s=s.replace(a,'''          "(tcmalloc is disabled and build type is ${YB_BUILD_TYPE})")
  string(APPEND CMAKE_SHARED_LINKER_FLAGS " -Wl,--allow-shlib-undefined")
  ADD_EXE_LINKER_FLAGS("-Wl,--no-undefined -Wl,--no-allow-shlib-undefined")''',1)
open(p,'w').write(s)
PY
# gutil x86 atomics: inline asm (lock cmpxchg / xchg / lock xadd / mfence) is invisible
# to CDSPass, so C11Tester sees only the volatile loads/stores around them (tool problem
# T1, repro/asmcas.c). Use the equivalent seq_cst __atomic builtins (same instructions
# natively), so every RMW is modelled.
python3 - <<'PY'
import re
p='src/yb/gutil/atomicops-internals-x86.h'; s=open(p).read()
s,n1=re.subn(r'__asm__ __volatile__\("lock; cmpxchg[lq] %1,%2"\n\s*: "=a" \(prev\)\n\s*: "q" \(new_value\), "m" \(\*ptr\), "0" \(old_value\)\n\s*: "memory"\);',
  'prev = old_value;\n  __atomic_compare_exchange_n(ptr, &prev, new_value, false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);', s)
s,n2=re.subn(r'__asm__ __volatile__\("xchg[lq] %1,%0"[^\n]*\n\s*: "=r" \(new_value\)\n\s*: "m" \(\*ptr\), "0" \(new_value\)\n\s*: "memory"\);',
  'new_value = __atomic_exchange_n(ptr, new_value, __ATOMIC_SEQ_CST);', s)
s,n3=re.subn(r'__asm__ __volatile__\("lock; xadd[lq] %0,%1"\n\s*: "\+r" \(temp\), "\+m" \(\*ptr\)\n\s*: : "memory"\);',
  'temp = __atomic_fetch_add(ptr, temp, __ATOMIC_SEQ_CST);', s)
s,n4=re.subn(r'inline void MemoryBarrier\(\) \{\n  __asm__ __volatile__\("mfence" : : : "memory"\);',
  'inline void MemoryBarrier() {\n  __atomic_thread_fence(__ATOMIC_SEQ_CST);', s)
assert (n1,n2,n3,n4)==(2,2,4,1), (n1,n2,n3,n4)
open(p,'w').write(s)
PY
git diff python/yugabyte/build_postgres.py src/postgres/src/interfaces/libpq/libpq_check.pl CMakeLists.txt src/yb/gutil/atomicops-internals-x86.h > /home/bdemsky/mc/benchmarks/scripts/yugabyte/patch_build.diff
