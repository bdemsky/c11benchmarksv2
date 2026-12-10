#!/bin/bash
# usage: r.sh "<opts>" exe [tmo]
LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-review2 C11TESTER="$1" timeout -s KILL ${3:-120} ./$2 2>&1
echo "exit=$?"
