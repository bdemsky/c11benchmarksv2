#!/bin/bash
# usage: b.sh file.c [extra cflags] ; builds file.exe and file.ll
C11=/home/bdemsky/mc/benchmarks/wt-review2
P=/home/bdemsky/mc/benchmarks/wt-review2-llvm/build/libCDSPass.so
f=$1; shift
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -Xclang -load -Xclang $P -fpass-plugin=$P "$@" $f -S -emit-llvm -o ${f%.*}.ll -Wno-everything || exit 1
$cc -O1 -g -Xclang -load -Xclang $P -fpass-plugin=$P "$@" $f -o ${f%.*}.exe -L$C11 -lmodel -lpthread -Wno-everything
