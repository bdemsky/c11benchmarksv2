#!/bin/bash
# usage: cc.sh src [extra flags]
src=$1; shift
C11=/home/bdemsky/mc/benchmarks/wt-review
comp=clang-21; case $src in *.cc) comp=clang++-21;; esac
$comp -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I /home/bdemsky/mc/c11tester/include "$@" $src -o ${src%.*}.exe -L$C11 -lmodel -lpthread -Wno-everything
