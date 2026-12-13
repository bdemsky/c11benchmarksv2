#!/bin/bash
# usage (host): run_capture.sh <executions> <log> [extra c11tester opts]
# Runs the C11Tester-instrumented tracy-capture (server/TracyWorker.cpp) against the
# native size-reduced client test, which is restarted in a loop. Everything runs in a
# throwaway container (own network namespace and /tmp), so leftover clients die with it
# and several copies can run at once.
# (The old pad1..pad5 C11TESTER padding is gone: since c11tester 93bbe49 parse_options
# calls libc's getopt_long, not tracy's exported getopt port.)
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"
N="${1:-10}"; LOG="${2:-out/capture-x$N.log}"; CLIENT="${CLIENT:-./test_small_i10.native}"
export C11TESTER="-v1 -x$N $3"
exec docker run --rm -i ${NAME:+--name $NAME} -u "$(id -u):$(id -g)" -e HOME="$HOME" -e C11TESTER \
	-v /home/bdemsky/mc:/home/bdemsky/mc -w "$PWD" --cap-add SYS_PTRACE --security-opt seccomp=unconfined \
	--ulimit core=0 c11bench bash -c "
  (while [ ! -f /tmp/stop ]; do timeout 20 $CLIENT; done) &
  sleep 0.3
  ulimit -v 8000000; time timeout -s KILL ${TMO:-1800} ../../src/tracy/build/capture-c11/tracy-capture -o /tmp/c11cap.tracy -a 127.0.0.1 -f; echo rc=\$?
  touch /tmp/stop" > "$LOG" 2>&1
