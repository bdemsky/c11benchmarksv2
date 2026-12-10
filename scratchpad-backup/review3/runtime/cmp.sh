#!/bin/bash
# cmp.sh outfile files...
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/runtime
out=$1; shift
mkdir -p $S/cmptmp
cd /home/bdemsky/mc/benchmarks/wt-review3 && GENMC=/home/bdemsky/mc/ref/genmc/build/bin/genmc CDSPASS_PLUGIN=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so timeout 3000 python3 test/trust/compare.py -j ${J:-1} --timeout ${T:-30} --tmp $S/cmptmp "$@" > $out 2>&1
