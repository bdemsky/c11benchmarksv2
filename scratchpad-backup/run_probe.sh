#!/bin/bash
# Usage (host): scripts/brpc/run.sh c11|native BINARY GTEST_FILTER [EXECS] [TIMEOUT]
# Runs one gtest case of a brpc test binary under C11Tester fuzzing mode (c11)
# or natively, in the container with a 16g memory cap.
B=/home/bdemsky/mc/benchmarks
kind=$1 bin=$2 filt=$3 n=${4:-10} to=${5:-600}
cd $B/src/brpc/build-$kind/test
if [ $kind = c11 ]; then
  export C11TESTER="-v${V:-2} -x$n"   # -v2: executions are never "complete" (bvar sampler thread), so -v1 hides output
  [ -n "$NOSHIM" ] || pre="env LD_PRELOAD=$B/scripts/brpc/mdestroy_shim.so"   # NOSHIM=1: without the T2 workaround
fi
/usr/bin/time -f "wall %e s, maxrss %M KB" $B/scripts/brpc/dkm timeout $to env LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-once ./$bin --gtest_filter="$filt"
