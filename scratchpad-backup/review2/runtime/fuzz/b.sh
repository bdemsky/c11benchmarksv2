#!/bin/bash
# usage: b.sh file.c  -> file.exe
W=/home/bdemsky/mc/benchmarks/wt-review2
f=$1
case "$f" in
*.cc) clang++-21 -std=c++20 -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so $f -o ${f%.*}.exe -L$W -lmodel -lpthread -Wno-everything;;
*) clang-21 -I $W/test/trust/shim -include $W/test/trust/shim/genmc.h -I $W/include -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so $f -o ${f%.*}.exe -L$W -lmodel -lpthread -Wno-everything;;
esac
