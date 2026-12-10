#!/bin/bash
# Usage (host): scripts/arangodb/run.sh c11|native BINARY 'gtest-filter' EXECS TIMEOUT [extra gtest args]
# BINARY in build-<kind>/bin (arangodbtests, arangodb_schedulerperftest).
# c11: C11TESTER="$C11ARGS -x<EXECS>" (C11ARGS default -v1), LD_LIBRARY_PATH=lib-next.
# Log: logs/runs/<kind>-<filter>-x<EXECS>.txt (last line: rc and wall time).
B=/home/bdemsky/mc/benchmarks
kind=$1 bin=$2 filt=$3 n=${4:-10} to=${5:-1800}; shift 5
L=$B/scripts/arangodb/logs/runs; mkdir -p $L
log=$L/$kind-$(echo "$filt" | tr '/*:' '___')-x$n${TAG:+-$TAG}.txt
BD=$B/src/arangodb/build-$kind
# Each concurrent C11Tester run needs its own cwd: the model keeps program output in
# ./C11FuzzerTmp<pid>, and PIDs repeat across containers (tool problem T3).
RD=${RUNDIR:-$BD}; mkdir -p $RD; cd $RD
if [ $kind = c11 ]; then
  PRE=(env LD_LIBRARY_PATH=$B/lib-next C11TESTER="${C11ARGS:--v1} -x$n")
else
  PRE=(env -u C11TESTER); set -- --gtest_repeat=$n "$@"
fi
start=$(date +%s.%N)
$B/scripts/arangodb/dk-mem "${PRE[@]}" timeout -k 10 $to $BD/bin/$bin --gtest_filter="$filt" "$@" > $log 2>&1
rc=$?
end=$(date +%s.%N)
echo "rc=$rc wall=$(echo "$end - $start" | bc) s" | tee -a $log
