#!/bin/bash
# run_many.sh <binary> [runs]  -- run a harness repeatedly, count failures
B=$1; N=${2:-1000}; F=0
for i in $(seq 1 $N); do timeout 20 "$B" >/dev/null 2>/tmp/run_many_err.$$ || { F=$((F+1)); echo "run $i failed rc=$?"; head -3 /tmp/run_many_err.$$; }; done
rm -f /tmp/run_many_err.$$
echo "$B: runs=$N failures=$F"
