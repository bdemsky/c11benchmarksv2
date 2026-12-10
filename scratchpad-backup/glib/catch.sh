#!/bin/bash
# catch.sh <out> <prog...>: run prog; if an execution child passes 2 GB RSS, dump its stacks with gdb and kill it.
OUT=$1; shift
"$@" > $OUT.prog 2>&1 &
P=$!
for i in $(seq 600); do
	sleep 0.1
	kill -0 $P 2>/dev/null || { echo "exited"; exit 0; }
	C=$(ps -eo pid=,rss=,comm= | awk -v m=1000000 '$2>m {print $1}' | head -1)
	if [ -n "$C" ]; then
		gdb -nx -q -batch -iex "set debuginfod enabled off" -iex "set auto-load off" -p $C -ex "info threads" -ex "thread apply all bt 40" > $OUT 2>&1; echo gdbrc=$? >> $OUT
		kill -9 $C $P; echo "runaway pid $C"; exit 0
	fi
done
echo timeout; kill -9 $P
