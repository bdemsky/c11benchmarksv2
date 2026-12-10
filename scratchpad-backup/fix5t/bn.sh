#!/bin/bash
# usage: b.sh file.c [opts...]  -> builds and runs with each opts string (EXTRA=-D.., TMO=secs, N=lines, RAW=1 for full output)
C11=/home/bdemsky/mc/benchmarks/lib-next
PLUG=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so
f=$1; shift
exe=$(realpath ${f%.*})${SUF}.exe
case "$f" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I /home/bdemsky/mc/benchmarks/wt-fix5-timed/test/trust/shim -include /home/bdemsky/mc/benchmarks/wt-fix5-timed/test/trust/shim/genmc.h -I $C11/include";; esac
$cc -O1 -g -fpass-plugin=$PLUG $EXTRA "$f" -o "$exe" -L$C11 -lmodel -lpthread -Wno-everything || exit 1
ulimit -v 8000000
for o in "$@"; do echo "== [$o]"; s=$(date +%s.%N)
if [ -n "$RAW" ]; then LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-120} "$exe" 2>&1 | head -${N:-60}; echo "exit=${PIPESTATUS[0]}"
else LD_LIBRARY_PATH=$C11 C11TESTER="$o" timeout -s KILL ${TMO:-120} "$exe" 2>&1 | grep -aE "TruSt|buggy|livelock|Livelock|spin|Deadlock|BUG|bug|Total|assert|race|rc=|Aborted|Segm|nondet|lost|cut|OUT" | head -${N:-14}; echo "exit=${PIPESTATUS[0]}"; fi
echo "time=$(echo "$(date +%s.%N) - $s" | bc)"; done
