#!/bin/bash
# usage: run1.sh mode from to "<fuzzopts>" N : fuzz as N separate single-execution runs
cd "$(dirname "$0")"
export LC_ALL=C
W=/home/bdemsky/mc/benchmarks/wt-review2
mode=$1; fo=$4; N=$5
for s in $(seq $2 $3); do
  f=q_${mode}_$s
  python3 gen.py $s $mode > $f.c
  clang-21 -I $W/include -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so $f.c -o $f.exe -L$W -lmodel -lpthread -Wno-everything 2>/dev/null || { echo "seed $s: compile fail"; continue; }
  : > $f.fz; bad=0
  for i in $(seq 1 $N); do LD_LIBRARY_PATH=$W C11TESTER="-x 1 $fo" timeout -s KILL 20 ./$f.exe >> $f.fz 2>&1 || bad=$((bad+1)); done
  LD_LIBRARY_PATH=$W C11TESTER="-g" timeout -s KILL 60 ./$f.exe > $f.g 2>&1; rc2=$?
  grep '^OUT' $f.fz | sort -u > $f.fzs; grep '^OUT' $f.g | sort -u > $f.gs
  extra=$(comm -23 $f.fzs $f.gs | wc -l); miss=$(comm -13 $f.fzs $f.gs | wc -l)
  bug=$(grep -c "buggy executions: [1-9]\|abort\|Segm" $f.fz)
  echo "seed $s mode $mode: fz=$(wc -l < $f.fzs) g=$(wc -l < $f.gs) extra=$extra miss=$miss bad=$bad rc2=$rc2 bug=$bug"
  if [ $extra -eq 0 ] && [ $bad -eq 0 ] && [ $rc2 -eq 0 ] && [ $bug -eq 0 ]; then rm -f $f.exe $f.fz $f.g $f.fzs $f.gs $f.c; fi
done
