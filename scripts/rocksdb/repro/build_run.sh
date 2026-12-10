#!/bin/bash
# Usage (inside bin/dk): build_run.sh SRC.cc [EXECS]
cd "$(dirname "$0")"
export C11TESTER_DIR=/home/bdemsky/mc/benchmarks/lib-next CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so
b=${1%.cc}
/home/bdemsky/mc/benchmarks/bin/c++ -g -O0 $1 -o $b || exit 1
LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x${2:-100}" ./$b 2>&1 | grep -E "Data race|race detected|complete|buggy|Total" | sort | uniq -c
