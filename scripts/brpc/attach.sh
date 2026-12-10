#!/bin/bash
# usage: attach.sh SECS cmd...   run cmd, after SECS dump stacks of the newest process of it
secs=$1; shift
"$@" > /tmp/out.txt 2>&1 &
sleep $secs
for p in $(pgrep -f "$(basename $1)"); do echo "== $p $(grep VmRSS /proc/$p/status)"; gdb -p $p -batch -ex 'thread apply all bt 25' 2>&1 | grep -v "^\[New\|^\[Thread\|libthread_db" | head -60; done
kill -9 $(pgrep -f "$(basename $1)") 2>/dev/null
head -c 3000 /tmp/out.txt
