#!/bin/bash
# Reproducible build of blink (jart/blink @a19571e9) for C11Tester, plus a native baseline.
# Run on the host; everything executes inside the c11bench container via bin/dk.
set -e
B=/home/bdemsky/mc/benchmarks
DK=$B/bin/dk
SHA=a19571e9226c895996c698dd6e242f352ad54bef
fetch() {  # $1 = dir
  [ -d "$1/.git" ] && return
  mkdir -p "$1"; (cd "$1" && git init -q && git remote add origin https://github.com/jart/blink &&
    git fetch -q --depth 1 origin $SHA && git checkout -q FETCH_HEAD)
}
# configure must run in the same container invocation as make, or pass
# CONFIG_HOSTNAME=$(hostname): the Makefile re-runs ./configure whenever the
# hostname differs from config.mk, and every `dk` container has a new hostname.
post_configure() {  # $1 = dir
  # 1) libunwind is optional (debug backtraces only); its per-thread trace-cache
  #    key destructor re-enters C11Tester after the thread finished (tool bug,
  #    see status/blink.md), so drop it from both builds.
  sed -i 's|^#define HAVE_LIBUNWIND|// #define HAVE_LIBUNWIND (disabled for C11Tester, see status/blink.md)|' "$1/config.h"
  sed -i 's/-lunwind //; s/ -lunwind//' "$1/config.mk"
}
fetch $B/src/blink-native
(cd $B/src/blink-native && $DK bash -c 'CC=clang-21 ./configure >/dev/null' && post_configure . &&
  $DK bash -c 'make -j8 CONFIG_HOSTNAME=$(hostname) o//blink/blink o/third_party/gcc/x86_64/bin/x86_64-linux-musl-gcc o//test/func/lock_test.elf')
fetch $B/src/blink
(cd $B/src/blink && $DK bash -c 'CC=/home/bdemsky/mc/benchmarks/bin/cc ./configure > cfg-c11.log 2>&1' && post_configure . &&
  # 2) configure's sched_yield() probe segfaults under libmodel (tool bug: sched_yield
  #    before the model exists), so it wrongly reports "no"; restore the native answer.
  sed -i 's|^// #define HAVE_SCHED_YIELD|#define HAVE_SCHED_YIELD|' config.h &&
  $DK bash -c 'make -j8 CONFIG_HOSTNAME=$(hostname) o//blink/blink')
# Guest workload: test/func/lock_test.c with THREADS 4->2, ITERATIONS 10000->5,
# compiled with blink's own musl cross toolchain exactly like test/func/func.mk does.
cd $B/scripts/blink
sed -e 's/^#define THREADS    4/#define THREADS    2/' -e 's/^#define ITERATIONS 10000/#define ITERATIONS 5/' \
  $B/src/blink/test/func/lock_test.c > lock_test_small.c
MG=$B/src/blink-native/o/third_party/gcc/x86_64/bin/x86_64-linux-musl-gcc
$DK bash -c "$MG -static -O -g -c lock_test_small.c -o lock_test_small.o &&
  $MG -static -Wl,-z,max-page-size=65536 -Wl,-z,common-page-size=65536 lock_test_small.o -o lock_test_small.elf"
