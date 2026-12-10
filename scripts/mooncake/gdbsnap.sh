#!/bin/bash
# Usage (inside dk): gdbsnap.sh SECONDS BINARY ARGS...  -- runs BINARY under
# gdb + C11Tester (lib-next), following the fork into the execution process;
# after SECONDS it sends SIGINT to that process and prints all backtraces.
S=$1; shift
export LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/lib-next C11TESTER="${C11TESTER:--v1 -x1}"
( sleep $S; kill -INT $(pgrep -n -f "$(basename $1) ") ) &
gdb -batch -ex "set follow-fork-mode child" -ex "set detach-on-fork on" -ex "handle SIGINT stop" \
    -ex run -ex "info threads" -ex "thread apply all bt 30" ${GDBX:+-ex "$GDBX"} ${GDBX2:+-ex "$GDBX2"} ${GDBX3:+-ex "$GDBX3"} -ex kill --args "$@" 2>&1 | grep -v "^\[New \|^\[Thread\|^warning\|^\[Detaching\|^\[Attaching"
