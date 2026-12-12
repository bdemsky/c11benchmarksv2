#!/bin/bash
# usage: run.sh <executions> <log> [extra c11tester opts]; uses the wt-tracy libmodel.
# Everything runs in a throwaway container (own network namespace, own /tmp),
# so several copies can run at once; leftover client processes die with it.
#   LIB=<dir with libmodel.so>  WAIT=1 (spin on crash for gdb)  NAME=<container name>
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE/.."
N="${1:-10}"; LOG="${2:-triage/x$N.log}"; CLIENT="${CLIENT:-./test_small_i10.native}"
LIB="${LIB:-/home/bdemsky/mc/benchmarks/wt-tracy}"
# (no PAD: the old pad1..pad5 C11TESTER padding is gone, and libmodel now
# refuses stray words with exit 1; run_capture.sh)
export C11TESTER="-v1 -x$N $3"
exec docker run --rm -i ${NAME:+--name $NAME} -u "$(id -u):$(id -g)" -e HOME="$HOME" -e C11TESTER \
	-v /home/bdemsky/mc:/home/bdemsky/mc -w "$PWD" --cap-add SYS_PTRACE --security-opt seccomp=unconfined \
	--ulimit core=0 c11bench bash -c "
  (while [ ! -f /tmp/stop ]; do timeout 20 $CLIENT; done) &
  sleep 0.3
  time C11TESTER_SEGV_WAIT=${WAIT:-0} LD_LIBRARY_PATH=$LIB timeout -s KILL ${TMO:-900} ../../src/tracy/build/capture-c11/tracy-capture -o /tmp/c11cap.tracy -a 127.0.0.1 -f; echo rc=\$?
  touch /tmp/stop" > "$LOG" 2>&1
