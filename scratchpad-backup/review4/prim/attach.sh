#!/bin/bash
ulimit -v 8000000
export C11TESTER_SEGV_WAIT=1 LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-review4 C11TESTER="$2"
$1 > attach.out 2>&1 &
P=$!
sleep ${3:-12}
C=$(pgrep -P $P | head -1)
echo "parent $P child $C" 
echo $P $C > attach.pids
exec gdb -q -batch -p $C -ex "thread apply all bt 16"
