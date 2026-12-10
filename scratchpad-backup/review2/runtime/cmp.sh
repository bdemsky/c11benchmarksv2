#!/bin/bash
# cmp.sh outfile files...
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/runtime
out=$1; shift
cd /home/bdemsky/mc/benchmarks/wt-review2 && GENMC=/home/bdemsky/mc/ref/genmc/build/bin/genmc CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/wt-fix-pass/build/libCDSPass.so timeout 3000 python3 test/trust/compare.py -j ${J:-1} --timeout ${T:-30} --tmp $S/cmp2 "$@" > $out 2>&1
