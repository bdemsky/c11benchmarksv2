#!/bin/bash
# usage: gdbint.sh SECS prog args...  run prog under gdb (following forks into
# the child), after SECS send SIGINT to the largest process and print stacks.
secs=$1; shift
prog=$(basename $1)
( sleep $secs; p=$(ps -C $prog -o pid=,rss= --sort=-rss | head -1 | awk '{print $1}'); grep VmRSS /proc/$p/status; kill -INT $p ) &
gdb -batch -ex 'set follow-fork-mode child' -ex 'set detach-on-fork on' -ex run -ex 'thread apply all bt 30' -ex 'kill' --args "$@" 2>&1 | grep -v "^\[New Thread\|libthread_db"
