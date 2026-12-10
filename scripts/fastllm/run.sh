#!/bin/bash
# Usage (host): scripts/fastllm/run.sh c11|native TEST [EXECS] [TIMEOUT]
# Runs a fastllm CPU test with FT_NUMAS=1 FT_THREADS=4 (as in its ctest entry).
B=/home/bdemsky/mc/benchmarks
kind=$1 t=$2 n=${3:-10} to=${4:-600}
cd $B/src/fastllm/build-$kind
[ $kind = c11 ] && export C11TESTER="-v${V:-2} -x$n"
/usr/bin/time -f "wall %e s, maxrss %M KB" $B/scripts/fastllm/dkm env FT_NUMAS=1 FT_THREADS=4 timeout $to ./$t
