#!/bin/bash
# Run the KataGo GTP workload until an execution segfaults (it then spins,
# C11TESTER_SEGV_WAIT=1), attach gdb to it and inspect the read that
# produced the bad pointer.  Run inside the container (bin/dk).
cd /home/bdemsky/mc/benchmarks/src/katago/cpp
PS_DOCKER=${PS_DOCKER:-}
OUT=/home/bdemsky/mc/benchmarks/scripts/katago/out; mkdir -p $OUT
O="numSearchThreads=2,maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1"
printf 'boardsize 9\ngenmove b\ngenmove w\nquit\n' > $OUT/gtp.in
C11TESTER_SEGV_WAIT=1 C11TESTER="-x400" ./build-c11e/katago gtp -model tests/models/b1c6nbt.bin.gz \
  -config configs/gtp_example.cfg -override-config "$O" < $OUT/gtp.in > $OUT/run.txt 2>&1 &
RUN=$!
for i in $(seq 600); do
  sleep 1
  if grep -q "Segmentation fault" $OUT/run.txt; then break; fi
  kill -0 $RUN 2>/dev/null || { echo "run ended without segfault"; exit 1; }
done
sleep 2
# the spinning execution process: the busiest katago
P=$(ps -eo pid,pcpu,comm --sort=-pcpu | awk '$3=="katago"{print $1; exit}')
echo "spinning pid $P"
gdb -p $P -batch -x /home/bdemsky/mc/benchmarks/scripts/katago/inspect.gdb > $OUT/gdb.txt 2>&1
kill -9 $RUN $P 2>/dev/null
