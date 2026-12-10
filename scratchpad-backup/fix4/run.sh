#!/bin/bash
# usage: run.sh file.c OPT "C11TESTER opts" [extra cflags]
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4
C11=/home/bdemsky/mc/benchmarks/wt-next
P=${P:-/home/bdemsky/mc/benchmarks/wt-fix4-pass/build/libCDSPass.so}
f=$1; opt=$2; opts=$3; shift 3
exe=$S/$(basename $f).$opt.exe
clang-21 -$opt -g -fpass-plugin=$P -I$C11/include "$@" $f -o $exe -L$C11 -lmodel -lpthread -Wno-everything || exit 1
clang-21 -$opt -S -emit-llvm -fpass-plugin=$P -I$C11/include "$@" $f -o $S/$(basename $f).$opt.ll -Wno-everything
echo "marks: $(grep -c 'call.*@cds_spin_enter\|call.*@cds_zne' $S/$(basename $f).$opt.ll)"
( ulimit -v 8000000; cd $S; LD_LIBRARY_PATH=$C11 C11TESTER="$opts" timeout -s KILL ${TMO:-120} $exe 2>&1 | grep -E "TruSt:|buggy|Total|BUG|assert|INCOMPLETE|deadlock|Deadlock|complete|blocked" | head -12 )
