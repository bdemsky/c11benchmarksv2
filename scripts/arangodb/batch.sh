#!/bin/bash
# Usage: batch.sh KIND EXECS TIMEOUT TAG CASEFILE  (one run.sh call per test case)
R=/home/bdemsky/mc/benchmarks/scripts/arangodb/run.sh
for c in $(cat $5); do TAG=$4 $R $1 arangodbtests $c $2 $3; done
