#!/bin/bash
# usage: run.sh file.c [C11TESTER opts]  -> builds and runs under wt-review
src=$1; shift
C11=/home/bdemsky/mc/benchmarks/wt-fix-trust
HERE=/home/bdemsky/mc/c11tester/test/trust
exe=$(realpath ${src%.c}.exe)
clang-21 -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I $HERE/shim -include $HERE/shim/genmc.h -I $C11/include $src -o $exe -L$C11 -lmodel -lpthread -Wno-everything || exit 1
LD_LIBRARY_PATH=$C11 C11TESTER="${*:--g -v1}" timeout ${TMO:-60} $exe 2>&1 | grep -v '^$' | tail -${TAIL:-25}
