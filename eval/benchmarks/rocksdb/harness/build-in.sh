#!/bin/bash
# Inside the container: build-in.sh SRC OUT KIND WORK (called by build.sh)
set -e
SRC=$1 OUT=$2 KIND=$3 WORK=$4
case $KIND in
  native) CC=clang-21; CXX=clang++-21 ;;
  c11) CC=$TOOL/bin/cc; CXX=$TOOL/bin/c++ ;;
esac
PM="-ffile-prefix-map=$SRC=src -ffile-prefix-map=$WORK=build/$KIND"
cd "$WORK"
[ -f build.ninja ] || cmake -S "$SRC" -B . -G Ninja -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX -DCMAKE_C_FLAGS="$PM" -DCMAKE_CXX_FLAGS="$PM" \
  -DWITH_TESTS=ON -DWITH_ALL_TESTS=ON -DWITH_GFLAGS=OFF \
  -DWITH_LIBURING=OFF -DWITH_JEMALLOC=OFF -DWITH_SNAPPY=OFF -DWITH_LZ4=OFF \
  -DWITH_ZLIB=OFF -DWITH_ZSTD=OFF -DWITH_BZ2=OFF -DWITH_NUMA=OFF \
  -DWITH_TOOLS=OFF -DWITH_CORE_TOOLS=OFF -DWITH_BENCHMARK_TOOLS=OFF \
  -DWITH_TRACE_TOOLS=OFF -DROCKSDB_BUILD_SHARED=OFF \
  -DFAIL_ON_WARNINGS=OFF -DPORTABLE=1 > cmake.log
ninja -j${JOBS:-8} inlineskiplist_test write_buffer_manager_test db_write_test
cp -f inlineskiplist_test write_buffer_manager_test db_write_test "$OUT/"
