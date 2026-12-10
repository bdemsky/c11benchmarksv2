#!/bin/bash
# Rerun 2026-12-09: unmodified-size variants of lost_wakeup (kTrials=2000 and 40,
# sources in triage/) linked against build-c11 (current CDSPass) into bin/.
# Usage: dk scripts/halide/build_rerun.sh
set -e
B=/home/bdemsky/mc/benchmarks; S=$B/src/halide; T=$B/scripts/halide/triage
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
G=$S/build-c11/test/generator
for n in ${NS:-2000 40}; do
  $B/bin/c++ $GID -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime \
    $T/thread_pool_lost_wakeup_${n}_aottest.cpp -o $B/scripts/halide/bin/lost_wakeup$n \
    $G/libthread_pool_lost_wakeup.a $G/libthread_pool_lost_wakeup.runtime.a -ldl -lpthread
  echo "built scripts/halide/bin/lost_wakeup$n"
done
# keep_awake with loop counts reduced (keep_awake_small.diff); run with HL_NUM_THREADS=4
$B/bin/c++ $GID -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime \
  $B/scripts/halide/keep_awake_small_aottest.cpp -o $B/scripts/halide/bin/keep_awake_small \
  $G/libthread_pool_keep_awake.a $G/libthread_pool_keep_awake.runtime.a -ldl -lpthread
echo "built scripts/halide/bin/keep_awake_small"
