#!/bin/bash
# usage (on host): run.sh <executions> <logfile> [guest.elf]
# Runs the C11Tester-instrumented blink (default MODE) on the reduced lock_test guest.
HERE="$(cd "$(dirname "$0")" && pwd)"
N="${1:-10}"; LOG="${2:-$HERE/out/run-x$N.log}"; ELF="${3:-$HERE/lock_test_small.elf}"
cd "$HERE"
C11TESTER="-v1 -x$N" /home/bdemsky/mc/benchmarks/bin/dk bash -c \
  "time timeout -s KILL ${TMO:-1800} ../../src/blink/o//blink/blink $ELF; echo rc=\$?" > "$LOG" 2>&1
