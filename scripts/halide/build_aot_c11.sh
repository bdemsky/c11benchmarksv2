#!/bin/bash
# Usage: dk scripts/halide/build_aot_c11.sh TEST...   (e.g. thread_pool_lost_wakeup)
# Compiles/links Halide's own *_aottest.cpp with bin/c++ (CDSPass + libmodel)
# against the generator outputs of build-c11 (pipeline .a + runtime .a whose
# runtime IR was instrumented by rtlaunch.sh).  Flags are those CMake uses.
set -e
B=/home/bdemsky/mc/benchmarks
H=$B/src/halide; G=$H/build-c11/test/generator
mkdir -p $B/scripts/halide/bin
for t in "$@"; do
  $B/bin/c++ --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -std=c++17 -O0 -g \
    -I$H/test/common -I$H/tools -I$G -I$H/src/runtime \
    $H/test/generator/${t}_aottest.cpp -o $B/scripts/halide/bin/$t \
    $G/lib$t.a $G/lib$t.runtime.a -ldl -lpthread
  echo "built scripts/halide/bin/$t"
done
