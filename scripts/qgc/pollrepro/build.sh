#!/bin/bash
# bin/dk scripts/qgc/pollrepro/build.sh
cd "$(dirname "$0")"
/home/bdemsky/mc/benchmarks/bin/cc -g poll.c -o poll
clang-21 -g poll.c -o poll.native -pthread
/home/bdemsky/mc/benchmarks/bin/c++ -g -O1 -fPIC qthreadloop.cpp -o qthreadloop -I/home/bdemsky/mc/benchmarks/deps/qt612/c11/include -I/home/bdemsky/mc/benchmarks/deps/qt612/c11/include/QtCore -L/home/bdemsky/mc/benchmarks/deps/qt612/c11/lib -Wl,-rpath,/home/bdemsky/mc/benchmarks/deps/qt612/c11/lib -lQt6Core
clang++-21 -g -O1 -fPIC qthreadloop.cpp -o qthreadloop.native -I/home/bdemsky/mc/benchmarks/deps/qt612/native/include -I/home/bdemsky/mc/benchmarks/deps/qt612/native/include/QtCore -L/home/bdemsky/mc/benchmarks/deps/qt612/native/lib -Wl,-rpath,/home/bdemsky/mc/benchmarks/deps/qt612/native/lib -lQt6Core
clang-21 -shared -fPIC -O1 pollshim.c -o pollshim.so -ldl
