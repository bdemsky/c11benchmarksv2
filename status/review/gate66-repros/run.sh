#!/bin/bash
# Gate 66 repros. Usage: run.sh SCRATCH_DIR   (builds and runs there; never touches the worktrees)
set -u
R=$(cd "$(dirname "$0")" && pwd); S=${1:?scratch dir}; mkdir -p "$S/w"; cd "$S"
ulimit -v 8000000
B=$R/build.sh
$B $R/fort.cc fort2 -D_FORTIFY_SOURCE=2
$B $R/gaps.cc gaps
$B $R/streams.cc streams
$B $R/helpers.cc helpers
clang++-21 -std=c++20 -O1 -fPIC -c $R/lockred_helper.cc -o lockred_helper.o
$B $R/lockred2.cc lockred2 lockred_helper.o
cd w
echo "### M1a fortified pread (__pread_chk) on a proxy fd: expect 2 [AB]"
printf AB > data; C11TESTER='--file-proxy -x1' timeout -s KILL 20 ../fort2 2 2>&1 | grep pread
echo "### M1b/M2 calls outside the subset that neither stop nor match Linux"
for m in v p s a d c f l; do printf AB > data; rm -f newfile copy
  C11TESTER='--file-proxy -G' timeout -s KILL 20 ../gaps $m 2>&1 | grep -E "Linux|proxy stopped|coverage"; done
echo "### M3 --reduce-locks with an uninstrumented write in the critical section"
for o in "-G" "-G --reduce-locks"; do echo "== $o"
  C11TESTER="$o" timeout -s KILL 60 ../lockred2 2>&1 | grep -E "^OUT|buggy exec|representative|coverage"; done
echo "### m1 mkstemp leaves a host file before the proxy stops"
printf AB > data; C11TESTER='--file-proxy -x1' timeout -s KILL 20 ../streams k 2>&1 | grep -E "proxy stopped"; ls tmp* 2>/dev/null
echo "### m2 keep-helpers: sequential threads exhaust address space under random inproc (fork is fine)"
for r in fork inproc; do echo "== $r"
  MALLOC_TOP_PAD_=1048576 C11TESTER="-x3 --seed 1 --restore=$r" timeout -s KILL 60 ../helpers 100 2>&1 | grep -E "done|cannot create" | sort | uniq -c; done
