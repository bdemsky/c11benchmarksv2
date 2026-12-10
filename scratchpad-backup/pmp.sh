#!/bin/bash
# poor man's profiler: sample the busiest process's stacks with gdb
cd /home/bdemsky/mc/benchmarks/scripts/halide
C11TESTER="-x1" ./bin/lost_wakeup100 > /tmp/lw.txt 2>&1 &
sleep 25
for i in $(seq 2); do
  P=$(ps -eo pid,pcpu,comm --sort=-pcpu | awk '$3 ~ /lost_wake/{print $1; exit}')
  gdb -p $P -batch -ex "bt 12" 2>&1 | grep -E "^#|rror|ptrace" | sed 's/0x[0-9a-f]* in //' | cut -c1-110
  echo ----
  sleep 3
done
kill -9 %1 2>/dev/null; pkill -9 -x lost_wakeup100
