#!/bin/bash
# Tool bug (snapshot.cc:164, from 5439a72): if the C11Tester process is PID 1
# (docker run without --init, e.g. `bin/dk ./t`), each forked execution sees
# getppid()==1, thinks its parent died, and _Exit(1)s:
#   "C11Tester: execution process 7 exited with status 1; run aborted"
# Under a shell (`bin/dk bash -c "./t; true"`; a lone command is exec-ed and is PID 1 again) or on the host it works.
cd "$(dirname "$0")"
B=/home/bdemsky/mc/benchmarks/bin
$B/dk $B/cc -O1 t.c -o t
echo "== direct (PID 1):";   C11TESTER=-x3 timeout 60 $B/dk ./t 2>&1 | tail -1
echo "== under bash:";       C11TESTER=-x3 timeout 60 $B/dk bash -c "./t; true" 2>&1 | tail -1
