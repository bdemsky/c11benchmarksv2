#!/bin/bash
# Usage: classify.sh BINDIR LOG...  (run inside bin/dk)
# Lists each distinct race site: the first DEPTH (default 3) frames after
# libmodel of every "Race detected at location" stack, symbolized, with count.
# Also counts other report kinds (bug/assert/segfault/deadlock lines).
T=$1; shift
DEPTH=${DEPTH:-8}
SRCPAT=${SRCPAT:-mooncake/}
sym() { # frame -> "func file:line"
  local frame=$1 obj inner off
  obj=${frame%%(*}; inner=${frame#*(}; inner=${inner%%)*}
  [ "${obj#./}" != "$obj" ] && obj=$T/${obj#./}
  case $inner in +0x*) off=${inner#+};;
    *) local s=${inner%+*}; local o=${inner##*+}
       local base=$(nm "$obj" 2>/dev/null | awk -v s="$s" '$3==s{print $1; exit}')
       [ -z "$base" ] && { echo "$inner"; return; }
       off=$(printf '0x%x' $((0x$base+o)));;
  esac
  addr2line -fiCpe "$obj" $(printf '%x' $((off-1))) 2>/dev/null | head -1 | sed "s#/home/bdemsky/mc/benchmarks/src/##g; s/ (discriminator [0-9]*)//"
}
for log in "$@"; do
  awk -v D=$DEPTH '/Race detected at location/{f=1;n=0;s="";next}
    f && /libmodel/ {next}
    f && NF==0 {if(n) print s; f=0; next}
    f {sub(/ \[0x[0-9a-f]*\]$/,""); if(n<D){s=s (n?"|":"") $0; n++} if(n==D){print s; f=0}}' "$log"
done | sort | uniq -c | sort -rn | while read n stack; do
  echo "$n x"
  IFS='|' read -ra fr <<<"$stack"
  # first frame, then first frame in project source (SRCPAT) if different
  first=$(sym "${fr[0]}"); echo "     ${first##* at }  [${first:0:70}]"
  for f in "${fr[@]:1}"; do l=$(sym "$f"); case $l in *" at $SRCPAT"*) [ "$l" != "$first" ] && echo "  -> ${l##* at }  [${l:0:70}]"; break;; esac; done
done
echo "--- other reports:"
cat "$@" | grep -E "BUG|Assert|assert|Segmentation|Deadlock|deadlock|Aborted|FAILED|Failure" | sed 's/[0-9a-fx]\{12,\}/ADDR/g' | sort | uniq -c | sort -rn | head -20
