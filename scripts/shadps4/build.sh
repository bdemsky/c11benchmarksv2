#!/bin/bash
# Configure+build shadPS4 (all deps vendored as submodules). Run under bin/dk.
#   build.sh c11 | native    -> src/shadps4/build-<mode>
set -e
MODE=${1:-c11}
S=/home/bdemsky/mc/benchmarks/src/shadps4
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
if [ "$MODE" = native ]; then CC=clang-21; CXX=clang++-21; else CC=/home/bdemsky/mc/benchmarks/bin/cc; CXX=/home/bdemsky/mc/benchmarks/bin/c++; fi
B=$S/build-$MODE
cmake -S $S -B $B -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
  -DCMAKE_C_FLAGS="$GID" -DCMAKE_CXX_FLAGS="$GID" -DCMAKE_EXE_LINKER_FLAGS="$GID" -DCMAKE_SHARED_LINKER_FLAGS="$GID" \
  -DENABLE_DISCORD_RPC=OFF -DENABLE_UPDATER=OFF -DENABLE_TESTS=OFF
ninja -C $B -j8 shadps4
