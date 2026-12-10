#!/bin/bash
# Build the Qt QMutex/QWaitCondition probe instrumented (qtmutex) and native (qtmutex.native)
cd "$(dirname "$0")"
FL="--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 $(pkg-config --cflags --libs Qt6Core) -fPIC"
/home/bdemsky/mc/benchmarks/bin/c++ -O1 -g qtmutex.cpp -o qtmutex $FL
clang++-21 -O1 -g qtmutex.cpp -o qtmutex.native $FL
/home/bdemsky/mc/benchmarks/bin/c++ -O1 -g qtmutex_std.cpp -o qtmutex_std $FL
