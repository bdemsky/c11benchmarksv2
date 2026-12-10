#!/bin/bash
# Usage: dk scripts/fastllm/build.sh c11|native [targets...]   (CPU-only build)
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/fastllm
kind=$1; shift
if [ "$kind" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21"
fi
# container has gcc-16 without libstdc++-16-dev: clang picks gcc 16 and cannot find -lstdc++
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
export CFLAGS="$GID" CXXFLAGS="$GID" LDFLAGS="$GID"
mkdir -p $S/build-$kind; cd $S/build-$kind
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=Release -DUSE_CUDA=OFF -DUSE_NUMAS=ON \
  -DUNIT_TEST=ON -DCMAKE_EXPORT_COMPILE_COMMANDS=ON ..
ninja -j8 "$@"
