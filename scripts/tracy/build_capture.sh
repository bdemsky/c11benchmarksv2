#!/bin/bash
# Build tracy-capture (server side: server/TracyWorker.cpp) natively and with C11Tester.
set -e
B=/home/bdemsky/mc/benchmarks; T=$B/src/tracy
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
CPM=$B/deps/cpm-cache     # CPM downloads zstd, PPQSort, json (capstone from the system)
cd $T
J=${J:-8}
[ "${SKIP_NATIVE:-0}" = 1 ] || $B/bin/dk bash -c "export CPM_SOURCE_CACHE=$CPM; cmake -S capture -B build/capture-native -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 -DCMAKE_CXX_FLAGS=$GID -DCMAKE_C_FLAGS=$GID &&
  cmake --build build/capture-native -j$J --target tracy-capture"
# zstd (vendored, excluded by rule V), capstone and lz4 are compute-only: no plain-access instrumentation
# C11TESTER_DIR/CDSPASS_PLUGIN (e.g. lib-next) are not forwarded by bin/dk: export them inside
C11TESTER_PLAIN_SKIP='(/zstd/|/capstone/|tracy_lz4)' $B/bin/dk bash -c "ulimit -v 8000000; export CPM_SOURCE_CACHE=$CPM; \
  ${C11TESTER_DIR:+export C11TESTER_DIR=$C11TESTER_DIR;} ${CDSPASS_PLUGIN:+export CDSPASS_PLUGIN=$CDSPASS_PLUGIN;} \
  cmake -S capture -B build/capture-c11 -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++ -DCMAKE_CXX_FLAGS=$GID -DCMAKE_C_FLAGS=$GID &&
  cmake --build build/capture-c11 ${CLEAN:+--clean-first} -j$J --target tracy-capture"
