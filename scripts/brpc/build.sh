#!/bin/bash
# Usage: dk scripts/brpc/build.sh c11|native [targets...]
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/brpc
kind=$1; shift
if [ "$kind" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21"
fi
# container has gcc-16 without libstdc++-16-dev: clang picks gcc 16 and cannot find -lstdc++
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
# NO_PTHREAD_MUTEX_HOOK: brpc otherwise interposes pthread_mutex_* and forwards via RTLD_NEXT
export CFLAGS="$GID" CXXFLAGS="$GID -DNO_PTHREAD_MUTEX_HOOK" LDFLAGS="$GID"
mkdir -p $S/build-$kind; cd $S/build-$kind
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=Debug -DBUILD_UNIT_TESTS=ON \
  -DDOWNLOAD_GTEST=OFF -DBRPC_SYSTEM_GTEST_SOURCE_DIR=/usr/src/googletest \
  -DPROTOC_LIB=/usr/lib/x86_64-linux-gnu/libprotoc.so.32 -DGPERFTOOLS_TCMALLOC_AND_PROFILER=pthread -DGFLAGS_LIBRARY=/usr/lib/x86_64-linux-gnu/libgflags_nothreads.so -DBUILD_BRPC_TOOLS=OFF -DWITH_DEBUG_SYMBOLS=ON ..
ninja -j${JOBS:-8} "$@"
