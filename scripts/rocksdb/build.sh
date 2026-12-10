#!/bin/bash
# Build RocksDB test binaries (run inside bin/dk).
#   build.sh native|c11 TARGET...
# Rerunnable: configures once, then rebuilds only what changed.  For c11 the
# instrumented tree uses the lib-next runtime/plugin (override with env).
set -e
MODE=$1; shift
TARGETS=("$@")
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(write_buffer_manager_test)
B=/home/bdemsky/mc/benchmarks
SRC=$B/src/rocksdb
JOBS=${JOBS:-6}
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
case $MODE in
  native) CC=clang-21; CXX=clang++-21; BD=$SRC/build-native ;;
  c11) CC=$B/bin/cc; CXX=$B/bin/c++; BD=$SRC/build-c11 ;;
  *) echo "mode native|c11"; exit 1 ;;
esac
if [ ! -f $BD/build.ninja ]; then
  cmake -S $SRC -B $BD -G Ninja \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
    -DWITH_TESTS=ON -DWITH_ALL_TESTS=ON -DWITH_GFLAGS=OFF \
    -DWITH_LIBURING=OFF -DWITH_JEMALLOC=OFF -DWITH_SNAPPY=OFF -DWITH_LZ4=OFF \
    -DWITH_ZLIB=OFF -DWITH_ZSTD=OFF -DWITH_BZ2=OFF -DWITH_NUMA=OFF \
    -DWITH_TOOLS=OFF -DWITH_CORE_TOOLS=OFF -DWITH_BENCHMARK_TOOLS=OFF \
    -DWITH_TRACE_TOOLS=OFF -DROCKSDB_BUILD_SHARED=OFF \
    -DFAIL_ON_WARNINGS=OFF -DPORTABLE=1
fi
ninja -C $BD -j$JOBS "${TARGETS[@]}"
