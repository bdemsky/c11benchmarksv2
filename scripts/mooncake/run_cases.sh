#!/bin/bash
# Usage: run_cases.sh BINARY EXECS TIMEOUT LOGDIR CASE...
# Runs each gtest case under C11Tester (run.sh c11) and natively once, and
# appends a summary line per case to LOGDIR/summary.txt.
B=/home/bdemsky/mc/benchmarks
BIN=$1 N=$2 TO=$3 L=$4; shift 4
mkdir -p $L
for c in "$@"; do
  f=$L/${c//\//_}.txt
  $B/scripts/mooncake/run.sh native $BIN "$c" 1 $TO > $L/${c//\//_}.native.txt 2>&1
  $B/scripts/mooncake/run.sh c11 $BIN "$c" $N $TO > $f 2>&1; rc=$?
  nw=$(grep -o "wall [0-9.]*" $L/${c//\//_}.native.txt | cut -d' ' -f2)
  w=$(grep -o "wall [0-9.]*" $f | cut -d' ' -f2)
  tot=$(grep -o "Total executions: [0-9]*" $f | grep -o "[0-9]*$")
  bug=$(grep -o "buggy executions: [0-9]*" $f | grep -o "[0-9]*$")
  ok=$(grep -c "^\[       OK \]" $f); fail=$(grep -c "^\[  FAILED  \] [A-Z]" $f)
  races=$(grep -c "^Data race detected" $f)
  echo "$c rc=$rc execs=${tot:-?} buggy=${bug:-?} gtestOK=$ok gtestFAIL=$fail races=$races wall=${w:-?}s native=${nw:-?}s" | tee -a $L/summary.txt
done
