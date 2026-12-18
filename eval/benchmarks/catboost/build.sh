#!/bin/bash
# Build the catboost benchmark: bin/dk eval/benchmarks/catboost/build.sh SRC BUILD c11|native
# SRC = clean export of the pinned source with base.patch and the mutant patch applied.
# The c11 build uses $C11TESTER_DIR/$CDSPASS_PLUGIN (default: lib-next) through bin/cc, bin/c++.
set -e
B=/home/bdemsky/mc/benchmarks
S=$(realpath "$1"); O=$2; kind=${3:-c11}
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$C11TESTER_DIR/libCDSPass.so}
if [ "$kind" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++ -DCMAKE_ASM_COMPILER=clang-21"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 -DCMAKE_ASM_COMPILER=clang-21"
fi
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15   # image has gcc-16 without libstdc++-16-dev
export PYTHONPATH=$B/deps/pylib-catboost PATH=$PATH:$B/deps/pylib-catboost/bin
mkdir -p "$O"; O=$(realpath "$O"); cd "$O"
mkdir -p bin; cp -f $B/deps/ragel/bin/ragel bin/ragel
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_FLAGS="$GID" -DCMAKE_CXX_FLAGS="$GID" -DCMAKE_ASM_FLAGS="$GID" \
  -DCMAKE_EXE_LINKER_FLAGS="$GID" -DCMAKE_SHARED_LINKER_FLAGS="$GID" \
  -DCMAKE_C_STANDARD_LIBRARIES="-lc -lm" -DCMAKE_CXX_STANDARD_LIBRARIES="-lc -lm" \
  -DCUSTOM_ALLOCATORS=OFF -DCATBOOST_MAX_LINK_JOBS=2 \
  -DCMAKE_PROJECT_INCLUDE=$S/c11/project-include.cmake \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON $S > cmake.log
ninja -j${JOBS:-8} util/thread/ut/util-thread-ut c11-future-ut c11-chunk_queue-bench
