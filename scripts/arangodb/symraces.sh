#!/bin/bash
# Usage (host): symraces.sh LOG [BIN]  -- unique race sites: first 4 program frames, symbolized.
B=/home/bdemsky/mc/benchmarks; BIN=${2:-$B/src/arangodb/build-c11/bin/arangodbtests}
awk -v BN=$BN '/^Race detected at location/{n=0; s=""; on=1; next}
     on && index($0, BN"(+0x") { match($0,/\+0x[0-9a-f]+/); s=s" "substr($0,RSTART+1,RLENGTH-1); if(++n==4){print s; on=0} }
     on && /^$/ {on=0}' "$1" | sort | uniq -c | sort -rn > /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/sites.txt
while read cnt a1 a2 a3 a4; do
  echo "== $cnt x"
  $B/bin/dk addr2line -f -C -i -e $BIN $a1 $a2 $a3 $a4 </dev/null | paste - - | sed 's|/home/bdemsky/mc/benchmarks/src/arangodb/||' | awk '{ if (length($0)>220) print substr($0,1,220); else print }' | grep -v "^?? " | head -8
done < /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/sites.txt
