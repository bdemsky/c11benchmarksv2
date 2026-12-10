#!/bin/bash
# Usage: run_par.sh LIST N TIMEOUT LOGDIR JOBS  -- like run_all.sh c11, JOBS tests at a time
cd /home/bdemsky/mc/benchmarks/scripts/v8
list=$1 n=$2 to=$3 L=$4 j=$5; mkdir -p $L
xargs -P $j -I{} sh -c "./run.sh c11 {} $n $to > $L/{}.txt 2>&1" < $list
for t in $(cat $list); do f=$L/$t.txt
  echo "$t $(grep -oE 'rc=[0-9]+ wall_ms=[0-9]+' $f) $(grep -E 'complete, bug-free|buggy executions' $f | grep -oE '[0-9]+$' | tr '\n' ' ') races=$(grep -c 'Data race' $f) failexec=$(awk '/Program output from execution/{e=$NF} /: Failure/{print e}' $f | sort -u | wc -l) $(grep -E '\[BUG\]' $f | sort | uniq -c | tr -s ' ' | head -3 | tr '\n' ';')"
done
