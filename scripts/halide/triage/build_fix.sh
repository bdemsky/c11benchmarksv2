#!/bin/bash
# F1 triage: build-c11fix tree = build-c11 but runtime IR instrumented with the
# fixed CDSPass; then link the aottests with the fixed pass, into triage/bin.
# Usage: dk scripts/halide/triage/build_fix.sh TEST...
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/halide; T=$B/scripts/halide/triage
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
export CFLAGS="$GID" CXXFLAGS="$GID" LDFLAGS="$GID"
mkdir -p $S/build-c11fix; cd $S/build-c11fix
[ -f build.ninja ] || cmake -G Ninja -DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 \
  -DCMAKE_BUILD_TYPE=Release -DLLVM_DIR=$B/deps/llvm-22/LLVM-22.1.2-Linux-X64/lib/cmake/llvm -DClang_DIR=$B/deps/llvm-22/LLVM-22.1.2-Linux-X64/lib/cmake/clang \
  -DHalide_LLVM_SHARED_LIBS=OFF -DHalide_WASM_BACKEND=OFF -DWITH_PYTHON_BINDINGS=OFF -DWITH_TUTORIALS=OFF \
  -DWITH_SERIALIZATION=OFF -DWITH_DOCS=OFF -DWITH_UTILS=OFF -DWITH_TESTS=ON -DHalide_TARGET=host \
  -DCMAKE_C_COMPILER_LAUNCHER=$T/rtlaunch_fix.sh ..
G=$S/build-c11fix/test/generator
ninja -j8 $(for t in "$@"; do echo test/generator/lib$t.a test/generator/lib$t.runtime.a; done) || true
export CDSPASS_PLUGIN=$B/wt-halide-llvm/build/libCDSPass.so
mkdir -p $T/bin
for t in "$@"; do
  $B/bin/c++ $GID -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime \
    $S/test/generator/${t}_aottest.cpp -o $T/bin/$t $G/lib$t.a $G/lib$t.runtime.a -ldl -lpthread
  echo "built $T/bin/$t"
done
