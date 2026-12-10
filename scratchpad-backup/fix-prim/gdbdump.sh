#!/bin/bash
# gdbdump.sh <seconds> <out> <prog...>
S=$1; shift; O=$1; shift
gdb -q -batch -ex "set follow-fork-mode child" -ex "set detach-on-fork on" -ex "handle SIGUSR1 SIGUSR2 SIGSEGV nostop noprint pass" \
    -ex run -ex "info threads" -ex "thread apply all bt 25" --args "$@" > $O 2>&1 &
G=$!
sleep $S
for p in $(pgrep -f "$1"); do [ $p != $G ] && kill -INT $p; done
sleep 2
wait $G
