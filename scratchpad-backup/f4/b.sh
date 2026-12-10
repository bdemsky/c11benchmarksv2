#!/bin/bash
# usage: b.sh file.c [opts...]  (C11 env: lib dir; default wt-fix4-prim)
C11=${C11:-/home/bdemsky/mc/benchmarks/wt-fix4-prim}
f=$1; shift
exe=$(realpath ${f%.*}).$(basename $C11)$EXTRA.exe
exe=${exe// /}
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so $EXTRA "$f" -o "$exe" -L$C11 -lmodel -lpthread -Wno-everything || exit 1
for o in "$@"; do echo "== [$o]"; (ulimit -v 8000000; LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-60} "$exe" 2>&1) | grep -aE "${PAT:-TruSt|buggy|livelock|Livelock|Deadlock|BUG|Total|assert|race|Aborted|Segm|nondet|lost|cut}" | head -${N:-14}; echo "exit=${PIPESTATUS[0]}"; done
