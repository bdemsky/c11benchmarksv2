#!/bin/bash
# usage (host): run_client.sh <executions> <log> [server|noserver]
# Runs the C11Tester-instrumented, size-reduced tracy client test. With "server" a native
# tracy-capture is restarted in a loop inside the same container so that every
# C11Tester execution gets a connected server.
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"
N="${1:-10}"; LOG="${2:-out/client-x$N.log}"; MODE="${3:-server}"; BIN="${BIN:-./test_small.c11}"
C11TESTER="-v1 -x$N" /home/bdemsky/mc/benchmarks/bin/dk bash -c "
  if [ $MODE = server ]; then
    rm -f out/stop; (while [ ! -f out/stop ]; do ../../src/tracy/build/capture-native/tracy-capture -o out/cap.tracy -a 127.0.0.1 -f >> out/cap-loop.log 2>&1; done) &
    sleep 0.3
  fi
  time timeout -s KILL ${TMO:-1800} $BIN; echo rc=\$?
  touch out/stop; sleep 0.5; p=$(pidof tracy-capture) && kill $p; true" > "$LOG" 2>&1
