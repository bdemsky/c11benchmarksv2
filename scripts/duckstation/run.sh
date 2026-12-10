#!/bin/bash
# Usage (host): scripts/duckstation/run.sh c11|native BIN 'Suite.Case' EXECS TIMEOUT [extra C11TESTER opts]
# c11 runs use lib-next via LD_LIBRARY_PATH; the loaded libmodel is printed (ldd).
B=/home/bdemsky/mc/benchmarks
if [ -z "$IN_DK" ]; then exec $B/scripts/duckstation/dkm env IN_DK=1 "$0" "$@"; fi
kind=$1 bin=$2 case=$3 n=$4 to=$5; shift 5
cd $B/src/duckstation/build-$kind/bin
if [ $kind != native ]; then
  export LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x$n $*"
  ldd ./$bin | grep libmodel
  echo "C11TESTER=$C11TESTER"
fi
s=$(date +%s%N)
timeout $to ./$bin --gtest_filter="$case"
r=$?
e=$(date +%s%N)
echo "rc=$r wall_ms=$(( (e - s) / 1000000 ))"
