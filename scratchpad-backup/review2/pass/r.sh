#!/bin/bash
# usage: r.sh exe [opts]
C11=/home/bdemsky/mc/benchmarks/wt-review2
exe=$1; shift
LD_LIBRARY_PATH=$C11 C11TESTER="${*:--g}" timeout -s KILL 60 ./$exe 2>&1 | tail -25
