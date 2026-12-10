#!/bin/bash
# usage: r.sh "<opts>" exe [timeout]
W=/home/bdemsky/mc/benchmarks/wt-review2
LD_LIBRARY_PATH=$W C11TESTER="$1" timeout -s KILL ${3:-120} ./$2 2>&1
echo "exit=$?"
