#!/bin/bash
C11=/home/bdemsky/mc/benchmarks/wt-review2; P=/home/bdemsky/mc/benchmarks/wt-review2-llvm/build/libCDSPass.so
f=$1; d=$(dirname $f)
for O in -O1 -O3; do
  err=$(clang-21 -I $C11/test/trust/shim -include $C11/test/trust/shim/genmc.h -I $C11/include -I $d -I $d/.. -I /home/bdemsky/mc/ref/genmc/include $O -g -fpass-plugin=$P -c $f -o /dev/null -Wno-everything -fno-crash-diagnostics 2>&1)
  if echo "$err" | grep -q "CDSPass\|Stack dump\|invalid IR"; then echo "FAIL $O $f"; echo "$err" | grep -m3 "CDSPass\|does not dominate\|invalid\|PHI"; fi
done
