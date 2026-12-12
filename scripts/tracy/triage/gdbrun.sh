#!/bin/bash
# usage: gdbrun.sh <executions> <log>  (runs tracy-capture under gdb in a container, stops at the crash)
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE/.."
N="${1:-10}"; LOG="${2:-triage/g.log}"; CLIENT="${CLIENT:-./test_small_i10.native}"
LIB="${LIB:-/home/bdemsky/mc/benchmarks/wt-tracy}"
# (no PAD: the old pad1..pad5 C11TESTER padding is gone, and libmodel now
# refuses stray words with exit 1; run_capture.sh)
export C11TESTER="-v1 -x$N $3"
exec docker run --rm -i ${NAME:+--name $NAME} -u "$(id -u):$(id -g)" -e HOME="$HOME" -e C11TESTER \
	-v /home/bdemsky/mc:/home/bdemsky/mc -w "$PWD" --cap-add SYS_PTRACE --security-opt seccomp=unconfined \
	--ulimit core=0 c11bench bash -c "
  (while [ ! -f /tmp/stop ]; do timeout 20 $CLIENT; done) &
  sleep 0.3
  LD_LIBRARY_PATH=$LIB timeout -s KILL ${TMO:-1200} gdb -q -nx -batch -iex 'set debuginfod enabled off' -x triage/drive.py -x ${POST:-triage/post.gdb} --args ../../src/tracy/build/capture-c11/tracy-capture -o /tmp/c11cap.tracy -a 127.0.0.1 -f; echo rc=\$?
  touch /tmp/stop" > "$LOG" 2>&1
