set -eu
export C11="$B/wt-codexfix/release"
mkdir -p /work/full
cd /tmp
compare() {
 timeout -s KILL 600 python3 "$C11/test/hybrid/guided-compare.py" --runs 100 --seeds 10 --seed 101 "$@"
}
compare --groups '[[1,2],[1,3],[1,1],[1,1,2]]' /work/wsq >/work/full/WSQ.jsonl
compare --groups '[[1,2],[1,1],[1,3]]' /work/hhvm/guided --gtest_filter=ConcurrentSList.ConcurrentStress >/work/full/HHVM.jsonl
