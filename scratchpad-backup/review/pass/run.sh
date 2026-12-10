#!/bin/bash
# usage: run.sh src.c OPT C11TESTER_opts [extra cflags]
src=$1; opt=$2; copts=$3; shift 3
C11=/home/bdemsky/mc/benchmarks/wt-review
T=/home/bdemsky/mc/c11tester/test/trust
clang-21 $opt -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I $T/shim -include $T/shim/genmc.h -I $C11/include "$@" $src -o ${src%.c*}.exe -L$C11 -lmodel -lpthread -Wno-everything || exit 1
clang-21 $opt -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I $T/shim -include $T/shim/genmc.h -I $C11/include "$@" $src -S -emit-llvm -o ${src%.c*}.ll -Wno-everything
LD_LIBRARY_PATH=$C11 C11TESTER="$copts" timeout 60 ./${src%.c*}.exe 2>&1 | tail -25
