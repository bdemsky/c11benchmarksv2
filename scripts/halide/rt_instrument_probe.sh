#!/bin/bash
# Compile Halide runtime modules to LLVM IR exactly as Halide's CMake does
# (RUNTIME_CXX_FLAGS, x86_64 64-bit), once plain and once through the CDSPass
# plugin, and count C11Tester instrumentation calls in the result.
# Usage: dk scripts/halide/rt_instrument_probe.sh module...   (e.g. posix_threads)
S=/home/bdemsky/mc/benchmarks/src/halide/src/runtime
O=/home/bdemsky/mc/benchmarks/scripts/halide/probe; mkdir -p $O
P=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so
F="-O3 -std=c++17 -ffreestanding -fno-blocks -fno-exceptions -fno-unwind-tables -fno-vectorize -fno-threadsafe-statics -fno-rtti -fno-jump-tables -Wall -Wno-unused-function -Wno-sync-alignment -fpic -DCOMPILING_HALIDE_RUNTIME -DBITS_64 -DHALIDE_VERSION=22.0.0 -DHALIDE_VERSION_MAJOR=22 -DHALIDE_VERSION_MINOR=0 -DHALIDE_VERSION_PATCH=0 -m64 -target x86_64-unknown-unknown-unknown -emit-llvm -S"
for m in "$@"; do
  clang-21 $F -o $O/$m.plain.ll $S/$m.cpp || exit 1
  clang-21 -Xclang -load -Xclang $P -fpass-plugin=$P $F -o $O/$m.cds.ll $S/$m.cpp || exit 1
  echo "$m: plain atomics $(grep -cE 'atomicrmw|cmpxchg|load atomic|store atomic|fence' $O/$m.plain.ll), instrumented: remaining native atomics $(grep -cE 'atomicrmw|cmpxchg|load atomic|store atomic|fence ' $O/$m.cds.ll), cds calls $(grep -cE 'call .*@cds_' $O/$m.cds.ll)"
  grep -oE '@cds_[a-z_0-9]+' $O/$m.cds.ll | sort | uniq -c | sort -rn | head -12
done
