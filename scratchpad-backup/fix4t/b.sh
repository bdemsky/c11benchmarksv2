#!/bin/bash
# usage: b.sh file.c [opts...]  -> builds and runs with each opts string
C11=/home/bdemsky/mc/benchmarks/wt-fix4-timed
f=$1; shift
exe=$(realpath ${f%.*}.exe)
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so $EXTRA "$f" -o "$exe" -L$C11 -lmodel -lpthread -Wno-everything || exit 1
ulimit -v 4000000
for o in "$@"; do echo "== [$o]"; LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-60} "$exe" 2>&1 | grep -aE "TruSt|buggy|livelock|Livelock|spin|Deadlock|BUG|bug|Total|assert|race|rc=|Aborted|Segm|nondet|lost|cut" | head -${N:-14}; echo "exit=${PIPESTATUS[0]}"; done
