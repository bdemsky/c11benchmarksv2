#!/bin/bash
# gdbdump.sh <seconds> <prog...>: run prog under gdb (following the model's forked
# execution child), interrupt it after N seconds and dump all thread stacks.
S=$1; shift
gdb -q -batch -ex "set follow-fork-mode child" -ex "set detach-on-fork on" -ex "handle SIGUSR1 SIGUSR2 SIGSEGV nostop noprint pass" \
    -ex run -ex "info threads" -ex "thread apply all bt 30" --args "$@" > gdbdump.out 2>&1 &
G=$!
sleep $S
P=$(pgrep -n -f "$1")
kill -INT $P
wait $G
grep -E "^#|^Thread|^\*? +[0-9]+ +Thread" gdbdump.out
