#!/bin/bash
# usage: run.sh file.c "opts" 
D=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review/prim
W=/home/bdemsky/mc/benchmarks/wt-review
T=/home/bdemsky/mc/c11tester/test/trust
src=$D/$1; opts=$2
cc=clang-21; case $src in *.cc|*.cpp) cc=clang++-21;; esac
$cc $XF -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I $T/shim -include $T/shim/genmc.h -I $W/include $src -o $src.exe -L$W -lmodel -lpthread -Wno-everything || exit 1
LD_LIBRARY_PATH=$W C11TESTER="$opts" timeout ${TMO:-60} $src.exe 2>&1 | tail -${TAIL:-25}
echo "rc=${PIPESTATUS[0]}"
