#!/bin/bash
# Host script. Build, then start runs A and B concurrently in this directory.
B=/home/bdemsky/mc/benchmarks; cd $B/scripts/arangodb/repro
$B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so cc -O1 outclash.c -o outclash
$B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER='-v1 -x10' timeout 60 ./outclash A > out-A.txt 2>&1 &
$B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER='-v1 -x10' timeout 60 ./outclash B > out-B.txt 2>&1 &
wait
echo "run A log contains B lines: $(grep -c 'run B' out-A.txt); run B log contains A lines: $(grep -c 'run A' out-B.txt)"
ls C11FuzzerTmp* 2>/dev/null
