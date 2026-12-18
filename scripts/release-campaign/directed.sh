set -eu
export C11="$B/wt-codexfix/release"
mkdir -p /work/full
run_group() {
 local test=$1 groups exe filter
 if [[ "$test" = Concurrent* ]];then
  groups='[[1,2],[2,2]]'
  exe=rocks
  filter=--gtest_filter=InlineSkipTest.$test
 else
  groups='[[1,2],[1,1],[2,2],[1,1,2]]'
  exe=lf
  filter=+TLockFreeQueueTests::$test
 fi
 mkdir -p "/tmp/$test"
 cd "/tmp/$test"
 timeout -s KILL 900 python3 "$B/wt-codexfix/test/hybrid/guided-compare.py" --runs 100 --seed 101 --seeds 10 --groups "$groups" "/work/$exe" "$filter" >"/work/full/$test.jsonl" 2>"/work/full/$test.err"
}
export -f run_group
printf '%s\n' ConcurrentInsert{1,2,3} ConcurrentInsertWithHint{1,2,3} TestDequeueAll{SingleConsumer,MultipleConsumers} |xargs -P4 -n1 bash -ec 'run_group "$1"' _
