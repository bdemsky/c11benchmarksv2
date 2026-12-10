#!/bin/bash
# usage: run.sh LIBDIR file.c  -> "file genmc_complete c11_complete c11_buggy"
L=$1; f=$2; W=$(mktemp -d /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4/gcmp/w.XXXX)
T=/home/bdemsky/mc/benchmarks/wt-fix4-fuzz/test/trust
{ echo '#include <genmc.h>'; sed 's/\bassert(/__VERIFIER_assume(/g' $f; } > $W/a.c
g=$(cd $W; ulimit -v 6000000; timeout 120 /home/bdemsky/mc/ref/genmc/build/bin/genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr --disable-ipr --disable-bam --disable-helper -- -I$(dirname $f) a.c 2>&1 | grep -oP "complete executions explored: \K\d+"; true)
clang-21 -O1 -g -fpass-plugin=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -I $T/shim -include $T/shim/genmc.h -I $(dirname $f) -I $L/include $f -o $W/a.exe -L$L -lmodel -lpthread -Wno-everything 2>/dev/null
o=$(cd $W; ulimit -v 6000000; LD_LIBRARY_PATH=$L C11TESTER=-G timeout 120 ./a.exe 2>&1)
c=$(echo "$o" | grep -oP "TruSt: complete executions: \K\d+"); b=$(echo "$o" | grep -oP "TruSt: buggy executions: \K\d+")
echo "$(echo $f | sed 's#.*/wrong/##') genmc=${g:-?} c11=${c:-?} buggy=${b:-?}"
rm -rf $W
