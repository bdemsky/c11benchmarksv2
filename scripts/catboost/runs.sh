#!/bin/bash
# All CatBoost C11Tester workloads (randomized execution mode) + native baselines.
# Usage (host): scripts/catboost/runs.sh TAG [EXECS]   logs: logs/runs/TAG/
B=/home/bdemsky/mc/benchmarks
tag=$1 n=${2:-1000}
L=$B/scripts/catboost/logs/runs/$tag; mkdir -p $L
R=$B/scripts/catboost/run.sh
U=util/thread/ut/util-thread-ut
W=(
 "lfq-single|$U|+TLockFreeQueueTests::TestDequeueAllSingleConsumer"
 "lfq-multi|$U|+TLockFreeQueueTests::TestDequeueAllMultipleConsumers"
 "lfq-all|$U|+TLockFreeQueueTests"
 "lfstack-all|$U|+TLockFreeStackTests"
 "future-mt|c11-future-ut|+TFutureMultiThreadedTest"
 "future-async|c11-future-ut|+Async"
 "future-all|c11-future-ut|"
 "cq-ut|c11-chunk_queue-ut|"
)
for q in TOneOneQueue/1/1/8 TManyOneQueue_4/2/1/8 TManyOneQueue_16/2/1/8 TRelaxedManyOneQueue/2/1/8 TManyManyQueue/2/2/8 TRelaxedManyManyQueue/2/2/8 TOneOneQueue_String/1/1/8 TManyManyQueue_String/2/2/8 TRelaxedManyManyQueue_String/2/2/8; do
  W+=("cqb-${q//\//-}|c11-chunk_queue-bench|--benchmark_filter=^BM_CQ_$q/|--benchmark_min_time=1x")
done
W+=("lfqb-2-2-8|c11-chunk_queue-bench|--benchmark_filter=^BM_LF_TLockFreeQueue/2/2/8/|--benchmark_min_time=1x")
for w in "${W[@]}"; do
  IFS='|' read -r name bin a1 a2 <<< "$w"
  NOASLR=1 $R native 1 60 $bin $a1 $a2 > $L/$name.native.txt 2>&1
  NOASLR=1 $R c11 $n ${TO:-3600} $bin $a1 $a2 > $L/$name.c11.txt 2>&1
  printf "%-36s native %-8s c11 %-8s %s\n" $name "$(grep -o 'wall [0-9.]*' $L/$name.native.txt | cut -d' ' -f2)" \
    "$(grep -o 'wall [0-9.]*' $L/$name.c11.txt | cut -d' ' -f2)" \
    "$(grep -E 'Number of (complete|buggy)|Total executions' $L/$name.c11.txt | tr -s ' ' | tr '\n' ' ')" | tee -a $L/summary.txt
done
