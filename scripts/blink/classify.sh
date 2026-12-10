#!/bin/bash
# usage: classify.sh <binary> <log>
# Groups C11Tester race reports by the top frame inside <binary>, symbolizes it,
# shows the source line, and tags reports whose source line is a STATISTIC() update
# (blink's documented best-effort, TSan-ignored counters).
BIN="$1"; LOG="$2"; SRCROOT="${3:-/home/bdemsky/mc/benchmarks/src/blink}"
awk -v bin="$(basename "$BIN")" '
/^Race detected at location/ {inrace=1; got=0; next}
inrace && !got && index($0, bin"(+") { match($0, /\(\+0x[0-9a-f]+\)/); a=substr($0, RSTART+2, RLENGTH-3); got=1; next }
inrace && /^Data race detected/ { if (got) cnt[a]++; else cnt["none"]++; inrace=0 }
END { for (k in cnt) print cnt[k], k }' "$LOG" | sort -rn | while read c a; do
  [ "$a" = none ] && { echo "$c	(no frame in binary)"; continue; }
  loc=$(llvm-addr2line-21 -f -C -e "$BIN" "$a" | paste -sd' ')   # outermost inline frame skipped intentionally: use -i for first
  loc=$(llvm-addr2line-21 -i -f -C -e "$BIN" "$a" | head -2 | paste -sd' ')
  file=$(echo "$loc" | awk '{print $2}' | cut -d: -f1); line=$(echo "$loc" | awk '{print $2}' | cut -d: -f2)
  text=""; [ -f "$file" ] && [ "$line" -gt 0 ] 2>/dev/null && text=$(sed -n "${line}p" "$file" | sed 's/^ *//')
  tag=OTHER; echo "$text" | grep -q STATISTIC && tag=STAT
  echo "$c	$tag	$(echo $loc | sed "s|$SRCROOT/||")	| $text"
done
