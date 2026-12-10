#!/bin/bash
# Usage (host): scripts/v8/run.sh c11|native 'Suite.Case' EXECS TIMEOUT [extra C11TESTER opts] [-- extra V8 flags]
# Runs v8_unittests_c11 in scripts/v8/dkm (memory cap DK_MEM, default 16g).
# c11 runs use lib-next via LD_LIBRARY_PATH; the loaded libmodel is printed (ldd).
B=/home/bdemsky/mc/benchmarks
if [ -z "$IN_DK" ]; then exec $B/scripts/v8/dkm env IN_DK=1 V8FLAGS="$V8FLAGS" "$0" "$@"; fi
kind=$1 case=$2 n=$3 to=$4; shift 4
cd $B/src/v8/v8/out/$kind
if [ $kind != native ]; then
  export LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x$n $*"
  ldd ./v8_unittests_c11 | grep libmodel; md5sum $B/lib-next/libmodel.so
  echo "C11TESTER=$C11TESTER"
fi
echo "V8FLAGS=$V8FLAGS"
s=$(date +%s%N)
timeout $to ./v8_unittests_c11 --gtest_filter="$case" $V8FLAGS
r=$?
e=$(date +%s%N)
echo "rc=$r wall_ms=$(( (e - s) / 1000000 ))"
