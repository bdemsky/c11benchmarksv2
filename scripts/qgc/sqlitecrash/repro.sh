#!/bin/bash
# CDSPass emits IR that fails the verifier ("Instruction does not dominate all uses")
# on Qt's bundled sqlite3.c (fts5); clang then crashes in the Greedy Register Allocator.
#   bin/dk scripts/qgc/sqlitecrash/repro.sh
# reduced.ll: llvm-reduce output (55 lines; volatile load in a loop, inlined at O2).
# pre.ll / sqlite3_fts5.i: unreduced inputs (clang -E of qtbase 3rdparty/sqlite/sqlite3.c with -DSQLITE_ENABLE_FTS5).
cd "$(dirname "$0")"
P=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so
echo "== without CDSPass"; opt-21 -passes='default<O2>' reduced.ll -o /dev/null && echo ok
echo "== with CDSPass";    opt-21 -load-pass-plugin $P -passes='default<O2>' reduced.ll -o /dev/null 2>&1 | head -4
echo "== full TU through bin/cc (clang crash)"; [ -f sqlite3_fts5.i ] || xz -dk sqlite3_fts5.i.xz; [ -f sqlite3_fts5.i ] && /home/bdemsky/mc/benchmarks/bin/cc -c -O2 -w sqlite3_fts5.i -o /tmp/sqlite-crash.o 2>&1 | grep -E "Running pass" ; true
