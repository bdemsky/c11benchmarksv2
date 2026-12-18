#!/bin/bash
src=$1; out=$2
case "$src" in *.cc) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/wt/test/trust/shim -I /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/wt/include";; esac
$cc -O1 -g -fpass-plugin=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so "$src" -o "$out" -L/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/wt -lmodel -lpthread -Wno-everything
