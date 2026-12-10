#!/bin/bash
# Unattended continuation (started 2026-12-09): wait for the running native
# c11_unit_tests_dbms build, finish it, build the instrumented one (JOBS=6),
# then run the dbms-level gtests.  Log: logs/dbms-chain.txt; runs: logs/runs/dbms/.
B=/home/bdemsky/mc/benchmarks
S=$B/scripts/clickhouse
cd $B
while docker ps -q | xargs -r docker inspect -f '{{.Args}}' | grep -q "native c11_unit_tests_dbms"; do sleep 60; done
echo "== $(date) native build"
bin/dk scripts/clickhouse/build.sh native c11_unit_tests_dbms > $S/logs/build-native-dbms-2.txt 2>&1 || { echo "native build FAILED"; tail -20 $S/logs/build-native-dbms-2.txt; exit 1; }
echo "== $(date) c11 build"
bin/dk scripts/clickhouse/build.sh c11 c11_unit_tests_dbms > $S/logs/build-c11-dbms.txt 2>&1 || { echo "c11 build FAILED"; grep -m5 "FAILED\|error:" $S/logs/build-c11-dbms.txt; exit 1; }
echo "== $(date) runs"
$S/run.sh native 1 600 src/c11_unit_tests_dbms --gtest_list_tests > $S/logs/runs/dbms-list.txt 2>&1
TO=10800 $S/runs.sh dbms 200 src/c11_unit_tests_dbms 'MemoryTracker.*' 'MemoryTrackerLargeAllocationTrace*' 'OvercommitTracker.*'
echo "== $(date) done"
