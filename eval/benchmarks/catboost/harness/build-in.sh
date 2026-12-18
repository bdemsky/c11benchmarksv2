#!/bin/bash
# Inside the container: build-in.sh SRC OUT KIND WORK (called by build.sh)
set -e
SRC=$1 OUT=$2 KIND=$3 WORK=$4
DEPS=/home/bdemsky/mc/benchmarks/deps      # ragel 6.10 and the python modules the configure step needs
if [ "$KIND" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$TOOL/bin/cc -DCMAKE_CXX_COMPILER=$TOOL/bin/c++ -DCMAKE_ASM_COMPILER=clang-21"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 -DCMAKE_ASM_COMPILER=clang-21"
fi
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15   # the image has gcc-16 without libstdc++-16-dev
PM="-ffile-prefix-map=$SRC=src -ffile-prefix-map=$WORK=build/$KIND -ffile-prefix-map=$OUT=build/$KIND"
export PYTHONPATH=$DEPS/pylib-catboost PATH=$PATH:$DEPS/pylib-catboost/bin
cd "$WORK"
mkdir -p bin; cp -f $DEPS/ragel/bin/ragel bin/ragel
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_FLAGS="$GID $PM" -DCMAKE_CXX_FLAGS="$GID $PM" -DCMAKE_ASM_FLAGS="$GID" \
  -DCMAKE_EXE_LINKER_FLAGS="$GID" -DCMAKE_SHARED_LINKER_FLAGS="$GID" \
  -DCMAKE_C_STANDARD_LIBRARIES="-lc -lm" -DCMAKE_CXX_STANDARD_LIBRARIES="-lc -lm" \
  -DCUSTOM_ALLOCATORS=OFF -DCATBOOST_MAX_LINK_JOBS=2 \
  -DCMAKE_PROJECT_INCLUDE=$SRC/c11/project-include.cmake \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON "$SRC" > cmake.log
ninja -j${JOBS:-8} util/thread/ut/util-thread-ut c11-future-ut c11-chunk_queue-bench
cp -f util/thread/ut/util-thread-ut c11-future-ut c11-chunk_queue-bench "$OUT/"
