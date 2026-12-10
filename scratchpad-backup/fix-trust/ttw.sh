#!/bin/bash
# usage: ttw.sh LIBDIR BOUND [maxsecs]: seconds until the first execution hits the event bound
cd /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-trust/ps4
out=$(mktemp -p .)
start=$(date +%s.%N)
LD_LIBRARY_PATH=$1 C11TESTER="-v1 -g -b $2" setsid ./harness > $out 2>&1 &
pid=$!
lim=${3:-100}
while kill -0 $pid 2>/dev/null; do
  if grep -q "exceeded" $out; then break; fi
  now=$(date +%s.%N); if (( $(echo "$now - $start > $lim" | bc) )); then echo "b=$2: >$lim s"; kill -KILL -$pid; rm -f $out C11FuzzerTmp*; exit; fi
  sleep 0.2
done
now=$(date +%s.%N); echo "b=$2: $(echo "$now - $start" | bc) s"
kill -KILL -$pid 2>/dev/null; wait $pid 2>/dev/null; rm -f $out C11FuzzerTmp*
