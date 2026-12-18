#!/bin/bash
# Arm (D): C11Tester on the frozen shadPS4 harnesses (2026-12-09).
# The frozen tree (harness/shadps4) is copied to hsrc/ because build.sh writes
# obj/ and harness next to its sources; the copy's hashes are checked first.
# Usage: scripts/shadps4/run-harnesses.sh [build|random|exh]
set -e
B=/home/bdemsky/mc/benchmarks
H=$B/scripts/shadps4
DK=$B/bin/dk
case "${1:-all}" in
build|all)
	(cd $H/hsrc && grep -v '^#' FROZEN.sha256 | sha256sum -c --quiet)
	for c in pthread audioout font; do
		$DK env CXX=$B/bin/c++ $H/hsrc/$c/build.sh > $H/logs/build-$c.log 2>&1
		mkdir -p $H/hbuild/$c && cp $H/hsrc/$c/harness $H/hbuild/$c/
	done ;;&
random|all)
	for c in pthread audioout font; do
		(cd $H/hbuild/$c && $DK env C11TESTER="-x1000" timeout -s KILL 1800 ./harness \
			> $H/logs/random-$c.log 2>&1 || true)
	done ;;&
exh|all)
	# -g stops at the first bug; -G keeps going. -v1 prints one line per
	# complete/buggy execution, so the count survives the timeout.
	for c in pthread audioout font; do
		(cd $H/hbuild/$c && $DK env C11TESTER="-v1 -g" timeout -s KILL 1800 ./harness \
			> $H/logs/exh-$c.log 2>&1 || true)
	done ;;
esac
