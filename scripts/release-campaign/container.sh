#!/bin/bash
set -eu
B=${B:-$HOME/mc/benchmarks}
D=${D:-$(cd "$(dirname "$0")" && pwd)}
extra=()
if [[ ${BOUND:-} == rc ]]; then extra=(-e BOUND=rc -v "$D/rc6/c11tester:$B/wt-codexfix/release:ro" -v "$D/rc6/c11tester/test/hybrid/guided-compare.py:$B/wt-codexfix/test/hybrid/guided-compare.py:ro" -v "$D/rc6/c11tester/libmodel.so:$B/lib-next/libmodel.so:ro"); fi
exec docker run --rm "${extra[@]}" --network=none --memory=56g --memory-swap=56g --ulimit core=0 --ulimit nofile=4096:524288 --security-opt seccomp=unconfined --user "$(id -u):$(id -g)" -e B="$B" -e HOME=/tmp -v "$B:$B:ro" -v "$B/deps/yb-opt:/opt/yb-build:ro" -v "$D:/work" -w /work c11bench bash -c 'ulimit -v 8000000; exec timeout -s KILL 7200 "$@"' suite "$@"
