#!/bin/bash
# usage: run.sh file "opts"
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-prim
W=${W:-/home/bdemsky/mc/benchmarks/wt-fix-prim}
T=$W/test/trust
src=$S/$1; opts=$2
cc="clang-21 -I $T/shim -include $T/shim/genmc.h -I $W/include"; case $src in *.cc|*.cpp) cc="clang++-21 -std=c++20";; esac
$cc $XF -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so $src -o $src.exe -L$W -lmodel -lpthread -Wno-everything || exit 1
cd $S; LD_LIBRARY_PATH=$W C11TESTER="$opts" timeout ${TMO:-60} $src.exe 2>&1 | tail -${TAIL:-25}
echo "rc=${PIPESTATUS[0]}"
