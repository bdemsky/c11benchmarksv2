#!/bin/bash
# Usage: scripts/v8/run_all.sh c11|native N TIMEOUT LOGDIR  -- every test in tests.txt, one process each
cd /home/bdemsky/mc/benchmarks/scripts/v8
kind=$1 n=$2 to=$3 L=$4; mkdir -p $L
for t in $(cat tests.txt); do
  ./run.sh $kind $t $n $to > $L/$t.txt 2>&1
  f=$L/$t.txt
  echo "$t $(grep -oE 'rc=[0-9]+ wall_ms=[0-9]+' $f) $(grep -E 'complete, bug-free|buggy executions' $f | grep -oE '[0-9]+$' | tr '\n' ' ') races=$(grep -c 'Data race' $f) fail=$(grep -c ': Failure' $f) $(grep -E '\[BUG\]' $f | sort | uniq -c | tr -s ' ' | head -3 | tr '\n' ';')"
done
