#!/bin/bash
# Usage (host): scripts/clickhouse/run.sh c11|native EXECS TIMEOUT BINARY [args...]
# BINARY is relative to src/clickhouse/build-<kind>.  c11: C11Tester randomized execution mode,
# C11TESTER="-v${V:-1} -x EXECS", libmodel from lib-next (LD_LIBRARY_PATH, checked
# with ldd).  Runs in the container with a 16g memory cap; prints wall time.
B=/home/bdemsky/mc/benchmarks
kind=$1 n=$2 to=$3 bin=$4; shift 4
cd $B/src/clickhouse/build-$kind
if [ $kind = c11 ]; then
  export C11TESTER="-v${V:-1} -x$n ${C11EXTRA}"
  LDP=$B/lib-next
fi
exec $B/scripts/clickhouse/dkm env LD_LIBRARY_PATH=$LDP bash -c '
  [ -n "$LD_LIBRARY_PATH" ] && ldd '"$bin"' | grep libmodel
  s=$(date +%s.%N); timeout '"$to"' "$@"; rc=$?; e=$(date +%s.%N)
  echo "== exit $rc, wall $(python3 -c "print(round($e - $s, 3))") s"' run ./$bin "$@"
