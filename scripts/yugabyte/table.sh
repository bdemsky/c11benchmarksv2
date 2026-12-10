#!/bin/bash
# Markdown table of c11 runs with TAG ($1) next to native (TAG n) wall times.
L=/home/bdemsky/mc/benchmarks/scripts/yugabyte/logs/runs
echo "| Test | c11 execs (complete/buggy) | c11 wall | outcome | native (3 reps) |"
echo "|---|---|---|---|---|"
for f in $(ls -tr $L/c11-*-$1.txt); do
  b=$(basename $f -$1.txt); name=${b#c11-}; name=${name%-x*}
  ok=$(grep '^Number of complete' $f | awk '{print $NF}'); bug=$(grep '^Number of buggy' $f | awk '{print $NF}')
  w=$(grep -E '^rc=' $f | tail -1 | sed 's/.*wall=\([0-9.]*\).*/\1/'); rc=$(grep -E '^rc=' $f | tail -1 | sed 's/rc=\([0-9]*\).*/\1/')
  P=$(grep -c '\[  PASSED  \] 1' $f); F=$(grep -c '^\[  FAILED  \] [A-Z]' $f)
  k=$(grep -m1 -oE 'killed by signal [0-9]+' $f)
  if [ -n "$k" ]; then o="$k (rc $rc)"; elif [ "$rc" = 124 ]; then o="timeout, no execution finished"; else o="gtest pass $P, fail $F"; fi
  [ $(grep -c 'Data race' $f) -gt 0 ] && o="$o; $(grep -c 'Data race' $f) race reports"
  nf=$(ls $L/native-*${name#*-}-x3-n.txt 2>/dev/null | head -1); nw=$( [ -n "$nf" ] && grep -E '^rc=' $nf | sed 's/.*wall=\([0-9.]*\).*/\1/' )
  printf "| %s | %s/%s | %.1f s | %s | %s |\n" "$name" "${ok:--}" "${bug:--}" "$w" "$o" "${nw:+$(printf %.1f $nw) s}"
done
