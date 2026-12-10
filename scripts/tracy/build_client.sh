#!/bin/bash
# Build the size-reduced tracy client test (tests/tracy/test.cpp -> test_small.cpp)
# natively and with C11Tester. Run on host.
set -e
B=/home/bdemsky/mc/benchmarks; T=$B/src/tracy; S=$B/scripts/tracy
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15   # image has gcc-16 runtime w/o libstdc++-16-dev
ITERS=${ITERS:-2}; SUF=${SUF:-}
# Client features that need kernel tracing, signals-based sampling, crash signal handlers,
# extra helper threads or UDP broadcast are switched off with Tracy's own options.
DEFS="-DTRACY_ENABLE -DTRACY_NO_SAMPLING -DTRACY_NO_SYSTEM_TRACING -DTRACY_NO_CONTEXT_SWITCH \
 -DTRACY_NO_CRASH_HANDLER -DTRACY_NO_FRAME_IMAGE -DTRACY_NO_BROADCAST -DTRACY_ONLY_LOCALHOST \
 -DTRACY_NO_CALLSTACK -DTEST_ITERS=$ITERS"
python3 -I $S/make_test_small.py $T/tests/tracy/test.cpp $S/test_small.cpp
cd $S
for kind in ${KINDS:-native c11}; do
  if [ $kind = native ]; then CXX=clang++-21; else CXX=$B/bin/c++; fi
  $B/bin/dk bash -c "$CXX $GID -std=c++17 -O2 -g $DEFS -I$T/public -c $T/public/TracyClient.cpp -o TracyClient.$kind.o &&
    $CXX $GID -std=c++17 -O2 -g $DEFS -I$T/public -I$T/tests/tracy -c test_small.cpp -o test_small$SUF.$kind.o -Wno-unused-function &&
    $CXX $GID -rdynamic test_small$SUF.$kind.o TracyClient.$kind.o -o test_small$SUF.$kind -lpthread -ldl"
done
cp $T/tests/tracy/image.jpg $S/ 2>/dev/null || true
