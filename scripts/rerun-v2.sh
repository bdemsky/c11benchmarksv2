#!/bin/bash
# Arm (D) rerun of the frozen PCSX2 and shadPS4 harnesses on the fixed
# C11Tester (genmc-mode ed3577c, built in benchmarks/wt-once), 2026-12-09.
# Randomized execution: -x1000 per harness (threadedfilereader: 1000 fresh -x1 processes,
# see pcsx2/hbuild/tfr_loop.sh).  Exhaustive: -v1 -g (stops at the first
# bug).  30 minutes each; logs in logs-v2/.
B=/home/bdemsky/mc/benchmarks
LIB=$B/wt-once
DK=$B/bin/dk
OUT=$B/scripts/logs-v2
mkdir -p $OUT
run() {	# name dir mode
	local n=$1 d=$2 m=$3 opts
	[ $m = random ] && opts="-x1000" || opts="-v1 -g"
	( cd $d && /usr/bin/time -f "%e s" $DK env LD_LIBRARY_PATH=$LIB C11TESTER="$opts" \
		timeout -s KILL 1800 ./harness > $OUT/$m-$n.log 2>&1; echo "rc=$?" >> $OUT/$m-$n.log ) &
}
P=$B/scripts/pcsx2/hbuild
S=$B/scripts/shadps4/hbuild
for m in random exh; do
	run mtgs $P/mtgs $m; run mtvu $P/mtvu $m
	run sps4-pthread $S/pthread $m; run sps4-audioout $S/audioout $m; run sps4-font $S/font $m
done
run tfr $P/threadedfilereader exh
( cd $P && pass=0; fail=0; mkdir -p $OUT/tfr
  for i in $(seq 1 1000); do
	LD_LIBRARY_PATH=$LIB C11TESTER="-x1" timeout -s KILL 60 threadedfilereader/harness > $OUT/tfr/$i.out 2>&1
	if grep -q 'Number of buggy executions: 0' $OUT/tfr/$i.out && ! grep -q 'race\|BUG' $OUT/tfr/$i.out; then pass=$((pass+1)); rm $OUT/tfr/$i.out; else fail=$((fail+1)); fi
  done; echo "pass=$pass fail=$fail" > $OUT/random-tfr.log ) &
wait
echo done
