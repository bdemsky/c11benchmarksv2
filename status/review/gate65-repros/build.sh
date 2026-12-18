#!/bin/bash
P=/home/bdemsky/mc/benchmarks/wt-g65-llvm/build/libCDSPass.so
L=/home/bdemsky/mc/benchmarks/wt-codexfix
src=$1; out=${src%.*}
case $src in *.c) CC="clang-21 -std=c11";; *) CC="clang++-21 -std=c++20";; esac
$CC -O1 -g -fpass-plugin=$P -Xclang -load -Xclang $P $src -o $out -L$L -lmodel -lpthread -Wl,-rpath,$L
