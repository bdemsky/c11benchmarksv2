#!/bin/bash
# Usage (host): scripts/yugabyte/run.sh c11|native TEST-BINARY 'gtest-filter' EXECS TIMEOUT [extra args]
# TEST-BINARY: path under tests-* in the build root, e.g. tests-consensus/log-test
# c11: C11TESTER="$C11ARGS -x<EXECS>" (default -v1), LD_LIBRARY_PATH=lib-next (then libmodel
# resolves from lib-next; check with ldd). Runs in dk-yb (needs /opt/yb-build for rpaths).
# Each run gets a fresh TEST_TMPDIR. Log: logs/runs/<kind>-<bin>-<filter>-x<N>.txt
B=/home/bdemsky/mc/benchmarks
kind=$1 bin=$2 filt=$3 n=${4:-10} to=${5:-1800}; shift 5
if [ $kind = c11 ]; then R=$B/src/yugabyte__build/${YB_BUILD_TYPE:-release}-clang21-dynamic-ninja; else R=$B/src/yugabyte/build/${YB_BUILD_TYPE:-release}-clang21-dynamic-ninja; fi
L=$B/scripts/yugabyte/logs/runs; mkdir -p $L
log=$L/$kind-$(basename $bin)-$(echo "$filt" | tr '/*:' '___')-x$n${TAG:+-$TAG}.txt
T=$B/scripts/yugabyte/tmp/$kind-$$; rm -rf $T; mkdir -p $T
if [ $kind = c11 ]; then
  PRE=(env LD_LIBRARY_PATH=$B/lib-next C11TESTER="${C11ARGS:--v1} -x$n")
else
  PRE=(env -u C11TESTER); set -- --gtest_repeat=$n "$@"
fi
cd $R
start=$(date +%s.%N)
DK_MEM=${DK_MEM:-24g} $B/scripts/yugabyte/dk-yb "${PRE[@]}" TEST_TMPDIR=$T YB_TEST_TMPDIR=$T timeout -k 10 $to ./$bin --gtest_filter="$filt" "$@" > $log 2>&1
rc=$?
end=$(date +%s.%N)
echo "rc=$rc wall=$(echo "$end - $start" | bc) s" | tee -a $log
rm -rf $T
