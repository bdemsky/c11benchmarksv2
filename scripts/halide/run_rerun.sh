#!/bin/bash
# Usage: run_rerun.sh NAME EXECS TIMEOUT_S BINARY   (from scripts/halide; log logs/r1209-NAME.txt)
cd /home/bdemsky/mc/benchmarks/scripts/halide
n=$1; x=$2; t=$3; b=$4
s=$(date +%s.%N)
C11TESTER="-x$x" timeout $t ./dkm bin/$b > logs/r1209-$n.txt 2>&1
rc=$?; e=$(date +%s.%N)
echo "rc $rc wall $(echo "$e - $s" | bc)" >> logs/r1209-$n.txt
echo "$n rc=$rc"; tail -6 logs/r1209-$n.txt
