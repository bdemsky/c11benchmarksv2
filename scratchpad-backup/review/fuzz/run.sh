#!/bin/bash
# usage: run.sh exe "opts" [timeout]
LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-review C11TESTER="$2" timeout ${3:-60} ./$1
echo "rc=$?"
