#!/bin/bash
# usage: b.sh file.c [opts...]  -> builds and runs with each opts string (EXTRA=-D..., TMO, N, RAW=1)
C11=/home/bdemsky/mc/benchmarks/wt-review4
P=/home/bdemsky/mc/benchmarks/wt-review4-llvm/build/libCDSPass.so
ulimit -v 8000000
f=$1; shift
exe=$(realpath ${f%.*})${TAG}.exe
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -fpass-plugin=$P $EXTRA "$f" -o "$exe" -L$C11 -lmodel -lpthread -Wno-everything || exit 1
for o in "$@"; do echo "== [$o]"; if [ -n "$RAW" ]; then LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-60} "$exe" 2>&1 | head -${N:-60}; else
LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-60} "$exe" 2>&1 | grep -aE "TruSt|buggy|livelock|Livelock|spin|Deadlock|deadlock|BUG|bug|Total|assert|race|rc=|Aborted|Segm|nondet|lost|cut|OUT" | head -${N:-14}; fi; echo "exit=${PIPESTATUS[0]}"; done
