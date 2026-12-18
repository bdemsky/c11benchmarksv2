set -eu
export C11=$B/wt-codexfix/release
mkdir -p /work/cap
cd /tmp
repeat() {
 local k=$1 spec=$2 exe=$3 filter=$4
 timeout -s KILL 720 python3 "$B/wt-codexfix/test/hybrid/guided-compare.py" --runs 100 --seeds 10 --seed 101 --groups "$spec" --targets 1024 "/work/$exe" "$filter" >"/work/cap/$k.jsonl" 2>"/work/cap/$k.err"
}
repeat V8 '[[1,1],[1,1,1]]' v8-guided --gtest_filter=AsAtomic8.CompareAndSwap_Concurrent & v=$!
repeat HHVM '[[1,2],[1,1],[1,3]]' hhvm/guided --gtest_filter=ConcurrentSList.ConcurrentStress & h=$!
repeat TestDequeueAllMultipleConsumers '[[1,2],[1,1],[2,2],[1,1,2]]' lf +TLockFreeQueueTests::TestDequeueAllMultipleConsumers
wait "$h"
wait "$v"
