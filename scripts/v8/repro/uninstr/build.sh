#!/bin/bash
# run under bin/dk from this directory
set -e
B=/home/bdemsky/mc/benchmarks
clang-21 -O1 -c native_store.c -o native_store.o
C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so $B/bin/cc -O1 -g main.c native_store.o -o uninstr
