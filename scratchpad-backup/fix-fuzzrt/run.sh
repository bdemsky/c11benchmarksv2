#!/bin/bash
# usage: run.sh exe "opts" [timeout]
ulimit -v 40000000
LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-fix-fuzzrt C11TESTER="$2" timeout ${3:-60} $1
echo "rc=$?"
