#!/bin/bash
# Arm (D): C11Tester on the frozen PCSX2 harnesses. Run from the host:
#   scripts/pcsx2/harness_runs.sh build|fuzz|tfrloop|exhaustive
# bin/dk does not forward OUT/CXX, so they are set inside the container with env.
B=/home/bdemsky/mc/benchmarks
H=$B/scripts/pcsx2/hbuild
cd "$H" || exit 1
case "$1" in
build)
	(cd $B/harness/pcsx2 && grep -v '^#' FROZEN.sha256 | sha256sum -c) || exit 1
	for c in mtgs threadedfilereader mtvu; do
		$B/bin/dk env OUT=$H/$c CXX=$B/bin/c++ $B/harness/pcsx2/$c/build.sh > $c.log 2>&1 || echo "$c build failed"
	done ;;
fuzz)
	for c in mtgs threadedfilereader mtvu; do
		/usr/bin/time -f "%e s" -o $c.x1000.time env C11TESTER=-x1000 $B/bin/dk timeout -s KILL 3000 $c/harness > $c.x1000.out 2>&1 &
	done; wait ;;
tfrloop)	# one execution per process (the harness unlinks its image file at exit)
	mkdir -p tfr_loop; $B/bin/dk ./tfr_loop.sh 1000 ;;
exhaustive)
	for c in mtgs threadedfilereader mtvu; do
		/usr/bin/time -f "%e s" -o $c.g.time env C11TESTER=-g $B/bin/dk timeout -s INT -k 30 1800 $c/harness > $c.g.out 2>&1 &
	done; wait ;;
*) echo "usage: $0 build|fuzz|tfrloop|exhaustive"; exit 2 ;;
esac
