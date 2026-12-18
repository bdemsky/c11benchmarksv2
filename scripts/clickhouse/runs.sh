#!/bin/bash
# ClickHouse C11Tester workloads (randomized execution mode) + native baselines, one gtest
# case per run.  Usage (host): scripts/clickhouse/runs.sh TAG EXECS BINARY CASE...
# logs: logs/runs/TAG/
B=/home/bdemsky/mc/benchmarks
tag=$1 n=$2 bin=$3; shift 3
L=$B/scripts/clickhouse/logs/runs/$tag; mkdir -p $L
R=$B/scripts/clickhouse/run.sh
for c in "$@"; do
  name=${c//\*/ALL}
  $R native 1 120 $bin --gtest_filter="$c" > $L/$name.native.txt 2>&1
  $R c11 $n ${TO:-3600} $bin --gtest_filter="$c" > $L/$name.c11.txt 2>&1
  printf "%-62s native %-7s c11 %-8s %s | %s\n" "$name" "$(grep -o 'wall [0-9.]*' $L/$name.native.txt | cut -d' ' -f2)" \
    "$(grep -o 'wall [0-9.]*' $L/$name.c11.txt | cut -d' ' -f2)" \
    "$(grep -E 'Number of (complete|buggy)|Total executions' $L/$name.c11.txt | grep -o '[0-9]*$' | tr '\n' '/')" \
    "$(grep -hoE '\[BUG\].*|Data race.*|FAILED.*' $L/$name.c11.txt | sort | uniq -c | sort -rn | head -3 | tr -s ' ' | tr '\n' ';')" | tee -a $L/summary.txt
done
