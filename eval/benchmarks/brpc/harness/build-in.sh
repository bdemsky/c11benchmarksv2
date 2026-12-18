#!/bin/bash
# Inside the container: build-in.sh SRC OUT KIND WORK (called by build.sh)
set -e
SRC=$1 OUT=$2 KIND=$3 WORK=$4
if [ "$KIND" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$TOOL/bin/cc -DCMAKE_CXX_COMPILER=$TOOL/bin/c++"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21"
fi
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15   # the image has gcc-16 without libstdc++-16-dev
PM="-ffile-prefix-map=$SRC=src -ffile-prefix-map=$WORK=build/$KIND"
# NO_PTHREAD_MUTEX_HOOK: brpc otherwise interposes pthread_mutex_* and forwards via RTLD_NEXT
export CFLAGS="$GID $PM" CXXFLAGS="$GID $PM -DNO_PTHREAD_MUTEX_HOOK" LDFLAGS="$GID"
cd "$WORK"
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=Debug -DBUILD_UNIT_TESTS=ON \
  -DDOWNLOAD_GTEST=OFF -DBRPC_SYSTEM_GTEST_SOURCE_DIR=/usr/src/googletest \
  -DPROTOC_LIB=/usr/lib/x86_64-linux-gnu/libprotoc.so.32 -DGPERFTOOLS_TCMALLOC_AND_PROFILER=pthread \
  -DGFLAGS_LIBRARY=/usr/lib/x86_64-linux-gnu/libgflags_nothreads.so -DBUILD_BRPC_TOOLS=OFF \
  -DWITH_DEBUG_SYMBOLS=ON -DCMAKE_BUILD_RPATH_USE_ORIGIN=ON -DCMAKE_BUILD_RPATH='$ORIGIN' "$SRC" > cmake.log
ninja -j${JOBS:-8} test_butil brpc_socket_unittest bthread_work_stealing_queue_unittest bthread_execution_queue_unittest
cd test
cp -f test_butil brpc_socket_unittest bthread_work_stealing_queue_unittest bthread_execution_queue_unittest \
  libbrpc-shared-debug.so cert1.crt cert1.key cert2.crt cert2.key "$OUT/"
