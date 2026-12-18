#!/bin/bash
# KataGo GTP workload under C11Tester (randomized execution mode).  Run on the host; it
# enters the container itself.  Usage:
#   run.sh batch THREADS NBATCH NEXEC   NBATCH runs of one process with -xNEXEC
#                                       (only execution 1 of each gets stdin!)
#   run.sh single THREADS N             N processes with -x1 (every execution
#                                       gets the GTP commands on stdin)
# Logs: out/<mode>-t<THREADS>/run<i>.txt
MODE=$1 T=$2; shift 2
K=/home/bdemsky/mc/benchmarks/src/katago/cpp
OUT=/home/bdemsky/mc/benchmarks/scripts/katago/out/$MODE-t$T; mkdir -p $OUT
IN=/home/bdemsky/mc/benchmarks/scripts/katago/out/gtp.in
printf 'boardsize 9\ngenmove b\ngenmove w\nquit\n' > $IN
O="numSearchThreads=$T,maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1"
CMD="./build-c11e/katago gtp -model tests/models/b1c6nbt.bin.gz -config configs/gtp_example.cfg -override-config $O"
cd $K
if [ $MODE = batch ]; then NB=$1 NX=$2
  # "; echo rc" keeps bash as PID 1 (tool aborts if it is PID 1: repro-pid1/)
  /home/bdemsky/mc/benchmarks/bin/dk bash -c "for i in \$(seq $NB); do
    s=\$(date +%s.%N); C11TESTER=-x$NX timeout 1800 $CMD < $IN > $OUT/run\$i.txt 2>&1; rc=\$?
    echo \"batch \$i rc=\$rc secs=\$(awk \"BEGIN{print \$(date +%s.%N) - \$s}\")\"; done"
else N=$1
  /home/bdemsky/mc/benchmarks/bin/dk bash -c "s=\$(date +%s.%N); for i in \$(seq $N); do
    C11TESTER='-x1 -v1' timeout 300 $CMD < $IN > $OUT/run\$i.txt 2>&1; echo \"\$i rc=\$?\"; done | grep -v 'rc=0\$';
    echo \"total secs=\$(awk \"BEGIN{print \$(date +%s.%N) - \$s}\")\""
fi
