#!/bin/bash
# usage: classify.sh <binary> <log> : race reports grouped by top frame in <binary> (symbolized)
BIN="$1"; LOG="$2"
awk -v bin="$(basename "$BIN")" '
/^Race detected at location/ {inrace=1; got=0; next}
inrace && !got && index($0, bin"(+") { match($0, /\(\+0x[0-9a-f]+\)/); a=substr($0, RSTART+2, RLENGTH-3); got=1; next }
inrace && /^Data race detected/ { if (got) cnt[a]++; else cnt["none"]++; inrace=0 }
END { for (k in cnt) print cnt[k], k }' "$LOG" | sort -rn | while read c a; do
  [ "$a" = none ] && { echo "$c	(no frame in binary)"; continue; }
  echo "$c	$(llvm-addr2line-21 -i -f -C -e "$BIN" "$a" | paste -sd' ' | sed 's|/home/bdemsky/mc/benchmarks/[^ ]*/\(server\|public\|capture\|zstd\)/|\1/|g' | cut -c1-250)"
done
