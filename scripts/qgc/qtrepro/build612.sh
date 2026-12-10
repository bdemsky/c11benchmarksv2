#!/bin/bash
# Build the Qt QMutex/QWaitCondition probes against the instrumented Qt 6.12.0 (deps/qt612/c11)
cd "$(dirname "$0")"
for p in qtmutex qtmutex_std; do
/home/bdemsky/mc/benchmarks/bin/c++ -O1 -g -fPIC $p.cpp -o $p.612 -I/home/bdemsky/mc/benchmarks/deps/qt612/c11/include -I/home/bdemsky/mc/benchmarks/deps/qt612/c11/include/QtCore -L/home/bdemsky/mc/benchmarks/deps/qt612/c11/lib -Wl,-rpath,/home/bdemsky/mc/benchmarks/deps/qt612/c11/lib -lQt6Core
clang++-21 -O1 -g -fPIC $p.cpp -o $p.612native -I/home/bdemsky/mc/benchmarks/deps/qt612/native/include -I/home/bdemsky/mc/benchmarks/deps/qt612/native/include/QtCore -L/home/bdemsky/mc/benchmarks/deps/qt612/native/lib -Wl,-rpath,/home/bdemsky/mc/benchmarks/deps/qt612/native/lib -lQt6Core
done
