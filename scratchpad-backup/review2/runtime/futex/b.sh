#!/bin/bash
# usage: b.sh t.c  -> t.exe
W=/home/bdemsky/mc/benchmarks/wt-review2
clang-21 -I $W/test/trust/shim -include $W/test/trust/shim/genmc.h -I $W/include -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so $1 -o ${1%.c}.exe -L$W -lmodel -lpthread -Wno-everything
