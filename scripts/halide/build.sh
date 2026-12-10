#!/bin/bash
# Usage: dk scripts/halide/build.sh native|c11 [targets...]
# Halide needs LLVM >= 22 at this SHA; the container has 21, so a vendored LLVM 22.1.2
# release (deps/llvm-22) is used for Halide itself.
# Halide itself and its generators are always built with plain clang-21; in the
# c11 tree only the x86-64 runtime IR is instrumented (rtlaunch.sh).
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/halide
kind=$1; shift
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15   # see brpc notes: gcc-16 w/o libstdc++
export CFLAGS="$GID" CXXFLAGS="$GID" LDFLAGS="$GID"
EXTRA=()
[ "$kind" = c11 ] && EXTRA=(-DCMAKE_C_COMPILER_LAUNCHER=$B/scripts/halide/rtlaunch.sh)
mkdir -p $S/build-$kind; cd $S/build-$kind
[ -f build.ninja ] || cmake -G Ninja -DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 \
  -DCMAKE_BUILD_TYPE=Release -DLLVM_DIR=/home/bdemsky/mc/benchmarks/deps/llvm-22/LLVM-22.1.2-Linux-X64/lib/cmake/llvm -DClang_DIR=/home/bdemsky/mc/benchmarks/deps/llvm-22/LLVM-22.1.2-Linux-X64/lib/cmake/clang \
  -DHalide_LLVM_SHARED_LIBS=OFF -DHalide_WASM_BACKEND=OFF -DWITH_PYTHON_BINDINGS=OFF -DWITH_TUTORIALS=OFF \
  -DWITH_SERIALIZATION=OFF -DWITH_DOCS=OFF -DWITH_UTILS=OFF -DWITH_TESTS=ON -DHalide_TARGET=host "${EXTRA[@]}" ..
ninja -j8 "$@"
