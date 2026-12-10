#!/bin/bash
# usage: run1.sh file.c [opt] [C11TESTER opts] ; builds like regress/run.sh and runs
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/pass
C11=/home/bdemsky/mc/benchmarks/wt-review3
P=/home/bdemsky/mc/benchmarks/wt-review3-llvm/build/libCDSPass.so
SHIM=$C11/test/trust/shim
f=$1; O=${2:--O1}; opts=${3:--g -v1}
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $SHIM -include $SHIM/genmc.h -I $C11/include";; esac
exe=$S/bin/$(basename $f).$O.exe; mkdir -p $S/bin
$cc $O -g -Xclang -load -Xclang $P -fpass-plugin=$P -mllvm -cds-verify $EXTRA $f -o $exe -L$C11 -lmodel -lpthread -Wno-everything || exit 1
[ -n "$IR" ] && $cc $O -Xclang -load -Xclang $P -fpass-plugin=$P -mllvm -cds-verify $EXTRA $f -S -emit-llvm -o $S/bin/$(basename $f).$O.ll -Wno-everything
cd $S/bin && LD_LIBRARY_PATH=$C11 C11TESTER="$opts" timeout -s KILL ${TMO:-60} $exe 2>&1 | grep -E "TruSt:|buggy|Total|BUG|assert|deadlock|Deadlock|blocked" | head -${N:-12}
