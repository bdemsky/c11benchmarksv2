#!/bin/bash
# Smoke-test QGC suites under C11Tester with the instrumented GLib (run-c11glib.sh),
# each spec run N times as separate processes, one at a time.
#   scripts/qgc/c11glib-batch.sh <runs> <Suite[:shard]>...
# Environment: as run-c11glib.sh (C11TESTER default "-x1", C11TESTER_DIR, GLIB_PREFIX,
# GST_PREFIX, MEM), T (timeout per run, default 900 s), TAG (log subdirectory, default glib).
# Logs: scripts/qgc/logs/$TAG/<spec>-<i>.log; one summary line per run in
# scripts/qgc/logs/$TAG/summary.txt (rc, wall, peak memory of the run's container cgroup,
# race reports, [BUG] lines, test totals).  rc 137 with "killed by signal 9" = the
# container hit its memory cap (runaway execution); rc 137 without it = timeout.
BENCH=/home/bdemsky/mc/benchmarks
N=$1; shift
TAG=${TAG:-glib}
L=$BENCH/scripts/qgc/logs/$TAG
mkdir -p $L
export C11TESTER=${C11TESTER:--x1}
for spec in "$@"; do
	s=${spec%%:*}; sh=""; [ "$spec" != "$s" ] && sh=${spec#*:}
	tag=$s${sh:+-${sh/\//of}}
	for i in $(seq $N); do
		log=$L/$tag-$i.log
		t0=$(date +%s)
		cidf=$L/.cid-$tag-$i; rm -f "$cidf"
		DK_CIDFILE=$cidf $BENCH/scripts/qgc/run-c11glib.sh $s "$sh" ${T:-900} > $log 2>&1 &
		P=$!
		peak=0	# the container cgroup's memory.peak (bytes; includes page cache)
		while kill -0 $P 2>/dev/null; do
			if [ -s "$cidf" ]; then
				r=$(cat /sys/fs/cgroup/system.slice/docker-$(cat $cidf).scope/memory.peak 2>/dev/null || echo 0)
				[ "$r" -gt "$peak" ] && peak=$r
			fi
			sleep 1
		done
		wait $P; rc=$?; rm -f "$cidf"
		tot=$(grep -E '^Totals:' $log | tail -1)
		echo "$tag #$i rc=$rc wall=$(( $(date +%s) - t0 ))s peakMem=$(echo "scale=1; $peak/1073741824" | bc)GB races=$(grep -c 'Data race' $log) bugs=$(grep -c '\[BUG\]' $log) $(grep -q 'killed by signal 9' $log && echo OOM) ${tot:-no-totals} | $(grep -E '^(Number of complete|Number of buggy)' $log | tr '\n' ' ')" >> $L/summary.txt
		tail -1 $L/summary.txt
	done
done
