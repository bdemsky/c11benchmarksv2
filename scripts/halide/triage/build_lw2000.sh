#!/bin/bash
# lost_wakeup with the original kTrials=2000, against the original (build-c11,
# stock CDSPass) and the fixed (build-c11fix, fixed CDSPass) runtimes.
set -e
B=/home/bdemsky/mc/benchmarks; S=$B/src/halide; T=$B/scripts/halide/triage
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
for v in orig fix; do
  if [ $v = fix ]; then G=$S/build-c11fix/test/generator; export CDSPASS_PLUGIN=$B/wt-halide-llvm/build/libCDSPass.so
  else G=$S/build-c11/test/generator; unset CDSPASS_PLUGIN; fi
  $B/bin/c++ $GID -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime \
    $T/thread_pool_lost_wakeup_2000_aottest.cpp -o $T/bin/lost_wakeup2000.$v \
    $G/libthread_pool_lost_wakeup.a $G/libthread_pool_lost_wakeup.runtime.a -ldl -lpthread
done
G=$S/build-c11/test/generator; unset CDSPASS_PLUGIN
$B/bin/c++ $GID -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime \
  $S/test/generator/thread_pool_keep_awake_aottest.cpp -o $T/bin/keep_awake.orig $G/libthread_pool_keep_awake.a $G/libthread_pool_keep_awake.runtime.a -ldl -lpthread
