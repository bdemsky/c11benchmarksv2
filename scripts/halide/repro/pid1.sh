#!/bin/bash
# Tool problem T7 (2026-12-09): a C11Tester program run as PID 1 (docker run
# without --init, e.g. bin/dk PROG directly) aborts at the first execution:
# "C11Tester: execution process N exited with status 1; run aborted".
# Cause: snapshot.cc (5439a72) child does prctl(PDEATHSIG) then
# `if (getppid() == 1) _Exit(EXIT_FAILURE);`, and the parent *is* PID 1.
# Any instrumented program shows it, e.g. the f1 repro:
cd /home/bdemsky/mc/benchmarks/scripts/halide/repro
C11TESTER=-x3 /home/bdemsky/mc/benchmarks/bin/dk ./f1_escaped_local.fixed 2>&1 | tail -1          # aborts
C11TESTER=-x3 /home/bdemsky/mc/benchmarks/bin/dk bash -c './f1_escaped_local.fixed; :' 2>&1 | tail -1  # runs
