#!/bin/bash
# catch2.sh <out> <prog...>: run prog under gdb following the execution child; at 1 GB RSS interrupt and dump stacks.
OUT=$1; shift
gdb -nx -q -batch -iex "set debuginfod enabled off" -ex "set follow-fork-mode child" -ex "set detach-on-fork on" \
  -ex "handle SIGUSR1 SIGUSR2 SIGSEGV SIGPIPE nostop noprint pass" -ex run -ex "info sharedlibrary" -ex "info threads" -ex "thread apply all bt 40" --args "$@" > $OUT 2>&1 &
G=$!
for i in $(seq 900); do
	sleep 0.1
	kill -0 $G 2>/dev/null || { echo "exited: $(grep -c '^done' $OUT)"; exit 0; }
	C=$(ps -eo pid=,rss=,comm= | awk -v m=1000000 '$2>m && $3!="gdb" {print $1}' | head -1)
	if [ -n "$C" ]; then kill -INT $C; sleep 20; kill -9 $C 2>/dev/null; wait $G; echo "runaway pid $C"; exit 0; fi
done
echo timeout; kill -9 $G
