#!/bin/bash
# usage: b.sh file.c [opts...]  -> builds and runs with each opts string
C11=${C11:-/home/bdemsky/mc/benchmarks/wt-fix2-prim}
f=$1; shift
exe=$(realpath ${f%.*}).$(basename $C11).exe
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so $EXTRA "$f" -o "$exe" -L$C11 -lmodel -lpthread -Wno-everything || exit 1
for o in "$@"; do echo "== [$o]"; LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-60} "$exe" 2>&1 | grep -E "TruSt|buggy|Deadlock|BUG|bug|Total|assert|race|rc=|Aborted|Segm|nondet|lost|cut" | head -${N:-14}; echo "exit=${PIPESTATUS[0]}"; done
