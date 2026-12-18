#!/bin/bash
# Run the QGC suites under C11Tester (randomized execution mode) with the DIAGNOSTIC poll shim
# (scripts/qgc/pollrepro/pollshim.so); see status/qgc.md (tool problem T4).
#   scripts/qgc/c11-batch.sh <executions> <Suite[:shard]>...
BENCH=/home/bdemsky/mc/benchmarks
X=$1; shift
# Memory guard: kill (by PID) any QGroundControl process above MAXRSS_GB (default 32).
( while sleep 5; do ps -eo pid=,rss=,args= | awk -v m=$(( ${MAXRSS_GB:-32} * 1048576 )) '$3 ~ /build-c11\/Debug\/QGroundControl$/ && $2>m {print $1}' | while read p; do echo "memguard: killing $p" >&2; kill -9 $p; done; done ) &
GUARD=$!
trap "kill $GUARD" EXIT
export QGC_PRELOAD=$BENCH/scripts/qgc/pollrepro/pollshim.so
for spec in "$@"; do
	s=${spec%%:*}; sh=""; [ "$spec" != "$s" ] && sh=${spec#*:}
	tag=$s${sh:+-${sh/\//of}}
	log=$BENCH/scripts/qgc/logs/c11-$tag-x$X.log
	t0=$(date +%s.%N)
	C11TESTER="-v1 -x$X" $BENCH/scripts/qgc/run.sh c11 $s "$sh" ${T:-3600} > $log 2>&1
	rc=$?
	echo "$tag x$X rc=$rc wall=$(echo "$(date +%s.%N) - $t0" | bc) $(grep -E '^(Number of|Total executions)' $log | tail -3 | tr '\n' ' ')" >> $BENCH/scripts/qgc/logs/c11-summary.txt
done
