#!/bin/sh
# usage: build.sh src.cc out [extra flags]
P=/home/bdemsky/mc/benchmarks/wt-g65-llvm/build/libCDSPass.so
L=/home/bdemsky/mc/benchmarks/wt-codex-file-proxy
src=$1; out=$2; shift 2
exec clang++-21 -std=c++20 -O1 -g -fpass-plugin=$P -Xclang -load -Xclang $P -I$L/include "$@" "$src" -o "$out" -L$L -lmodel -lpthread -Wl,-rpath,$L
