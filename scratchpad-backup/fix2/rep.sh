#!/bin/bash
# usage: rep.sh "<opts>" exe N  -- N separate single-execution runs; tally outcomes
W=${W:-/home/bdemsky/mc/benchmarks/wt-fix2-fuzz}
ok=0; bug=0; crash=0
for i in $(seq 1 $3); do
  out=$(LD_LIBRARY_PATH=$W C11TESTER="-x 1 $1" timeout -s KILL 60 ./$2 2>&1); rc=$?
  if [ $rc -ne 0 ]; then crash=$((crash+1)); echo "$out" > rep_crash_$(basename $2).txt
  elif echo "$out" | grep -q "buggy executions: 0"; then ok=$((ok+1))
  else bug=$((bug+1)); echo "$out" > rep_bug_$(basename $2).txt; fi
done
echo "$2 [$1] x$3: ok=$ok bug=$bug crash/timeout=$crash"
