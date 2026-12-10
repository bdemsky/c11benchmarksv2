#!/bin/bash
f=$1
TAIL=1000000 ./gm.sh $f --print-exec-graphs > ${f%.c}.gm 2>&1
TAIL=1000000 ./run.sh $f "-g -v2" > ${f%.c}.c11 2>&1
python3 /home/bdemsky/mc/benchmarks/wt-fix-trust/test/trust/rfdiff.py ${f%.c}.gm ${f%.c}.c11
