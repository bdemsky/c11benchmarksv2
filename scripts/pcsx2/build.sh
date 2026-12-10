#!/bin/bash
# Configure+build PCSX2 (headless: gsrunner + ctest binaries). Run under bin/dk.
#   build.sh native   -> src/pcsx2/build-native (clang-21)
#   build.sh c11      -> src/pcsx2/build-c11    (C11Tester wrappers)
set -e
MODE=${1:-c11}
S=/home/bdemsky/mc/benchmarks/src/pcsx2
P=/home/bdemsky/mc/benchmarks/deps/pcsx2/prefix
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
if [ "$MODE" = native ]; then CC=clang-21; CXX=clang++-21; else CC=/home/bdemsky/mc/benchmarks/bin/cc; CXX=/home/bdemsky/mc/benchmarks/bin/c++; fi
B=$S/build-$MODE
cmake -S $S -B $B -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
  -DCMAKE_C_FLAGS="$GID" -DCMAKE_CXX_FLAGS="$GID" -DCMAKE_EXE_LINKER_FLAGS="$GID" -DCMAKE_SHARED_LINKER_FLAGS="$GID" \
  -DCMAKE_PREFIX_PATH=$P -DCMAKE_BUILD_RPATH=$P/lib \
  -DENABLE_QT_UI=OFF -DUSE_VULKAN=OFF -DWAYLAND_API=OFF -DUSE_BACKTRACE=OFF -DENABLE_GSRUNNER=ON -DENABLE_TESTS=ON
ninja -C $B -j8 pcsx2-gsrunner common_test core_test
