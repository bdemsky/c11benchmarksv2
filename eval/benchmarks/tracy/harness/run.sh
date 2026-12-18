#!/bin/bash
# Run the tracy client workload with a native tracy-capture server.
# usage: run.sh <program> [program args]
#   C11TESTER   options for C11Tester (instrumented program only), passed through
#   CAPTURE     the tracy-capture server binary (default: ../server/tracy-capture next to
#               this script, i.e. build/server/tracy-capture in a run dir)
#   TMO         timeout for the program in seconds (default 600)
#   NOSERVER=1  run without a server (the client then only queues its data)
# The server is restarted in a loop on a free local port (TRACY_PORT), so every
# execution of the program streams its profile to a fresh capture. Runs in the
# current directory (links image.jpg there if missing). Exit status: the program's.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROG="$(realpath "$1")"; shift
CAPTURE="${CAPTURE:-$HERE/../build/server/tracy-capture}"
[ -e image.jpg ] || [ ! -e "$(dirname "$PROG")/image.jpg" ] || ln -s "$(dirname "$PROG")/image.jpg" image.jpg
WD="$(mktemp -d "${TMPDIR:-/tmp}/trc.XXXXXX")"
PORT=$(python3 -I -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')
export TRACY_PORT=$PORT
LOOP=
if [ -z "$NOSERVER" ]; then
  ( while [ ! -f "$WD/stop" ]; do
      timeout --foreground -s KILL 30 "$CAPTURE" -o "$WD/cap.tracy" -a 127.0.0.1 -p $PORT -f >> "$WD/capture.log" 2>&1 &
      echo $! > "$WD/cap.pid"; wait $!
    done ) &
  LOOP=$!
  sleep 0.3
fi
ulimit -v ${VMEM_KB:-8000000}
timeout --foreground -s KILL ${TMO:-600} "$PROG" "$@"
RC=$?
if [ -n "$LOOP" ]; then
  touch "$WD/stop"; kill $(cat "$WD/cap.pid" 2>/dev/null) 2>/dev/null; wait $LOOP 2>/dev/null
fi
if [ -n "$LOOP" ]; then
  echo "run.sh: server sessions: $(grep -c "Connecting to" "$WD/capture.log" 2>/dev/null), saved captures: $(grep -c "Saving trace" "$WD/capture.log" 2>/dev/null)" >&2
fi
[ -n "$KEEP_WD" ] && echo "run.sh: kept $WD" >&2 || rm -rf "$WD"
exit $RC
