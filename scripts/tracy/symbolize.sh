#!/bin/bash
# usage: symbolize.sh <binary> <log>  -> prints unique race-site stacks (top 4 frames in binary), symbolized
BIN="$1"; LOG="$2"
awk -v bin="$(basename "$BIN")" '
/^Race detected at location/ {inrace=1; n=0; key=""; next}
inrace && /\(\+0x[0-9a-f]+\)/ { if (index($0, bin"(+")) { match($0, /\(\+0x[0-9a-f]+\)/); a=substr($0, RSTART+2, RLENGTH-3); if (n<4) {key=key" "a; n++} } next }
inrace && /^Data race detected/ { cnt[key]++; inrace=0 }
END { for (k in cnt) print cnt[k], k }' "$LOG" | sort -rn | while read c addrs; do
  echo "== $c reports"
  llvm-addr2line-21 -f -i -C -p -e "$BIN" $addrs | sed 's|/home/bdemsky/mc/benchmarks/src/[^/]*/||'
done
