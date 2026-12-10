#!/bin/bash
# usage (host): run_payload_gate.sh <invocations> <executions-per-invocation>
# frame-timing-tests payload-gate (client/src/main.c) under C11Tester. The test arms
# alarm(5) before the first pthread_create; the pending alarm survives C11Tester's
# snapshot and kills the whole run after 5 s of wall time, so keep each invocation < 5 s
# (~12 ms/execution) and repeat.
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"; mkdir -p out
K="${1:-10}"; N="${2:-300}"
for i in $(seq $K); do
  C11TESTER="-v1 -x$N" /home/bdemsky/mc/benchmarks/bin/dk bash -c 'cd build-c11; time timeout -s KILL 60 ./frame-timing-tests payload-gate; echo rc=$?' > out/payload-gate-$i.log 2>&1
  echo "inv $i: races=$(grep -c 'Data race' out/payload-gate-$i.log) $(grep 'Total executions\|buggy executions' out/payload-gate-$i.log | paste -sd' ') $(grep 'real\|rc=' out/payload-gate-$i.log | paste -sd' ')"
done
