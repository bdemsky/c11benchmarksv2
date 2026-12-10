#!/bin/bash
# Protocol (a) size reduction (thread / iteration counts only).  Idempotent;
# writes scripts/rocksdb/reduce_sizes.diff.
S=/home/bdemsky/mc/benchmarks/src/rocksdb
cd $S
F=db/db_write_test.cc
# ConcurrentlyDisabledWAL: 10 threads x 10 puts -> 2 x 2
python3 - $F <<'P'
import sys, re
f = sys.argv[1]; s = open(f).read()
i = s.index('TEST_P(DBWriteTest, ConcurrentlyDisabledWAL)'); j = s.index('\nTEST', i + 1)
b = s[i:j]
b = b.replace('std::thread threads[10];', 'std::thread threads[2];').replace('for (int t = 0; t < 10; t++)', 'for (int t = 0; t < 2; t++)').replace('for (int i = 0; i < 10; i++)', 'for (int i = 0; i < 2; i++)')
s = s[:i] + b + s[j:]
i = s.index('TEST_P(DBWriteTest, IOErrorOnWALWritePropagateToWriteThreadFollower)'); j = s.index('\nTEST', i + 1)
s = s[:i] + s[i:j].replace('constexpr int kNumThreads = 5;', 'constexpr int kNumThreads = 2;') + s[j:]
open(f, 'w').write(s)
P
# InlineSkipList ConcurrentRead*/ConcurrentInsert*: 1000 rounds x 1000 keys -> 2 x 8
F=memtable/inlineskiplist_test.cc
python3 - $F <<'P'
import sys
f = sys.argv[1]; s = open(f).read()
for fn in ('static void RunConcurrentRead(', 'static void RunConcurrentInsert('):
    i = s.index(fn); j = s.index('\nTEST', i)
    s = s[:i] + s[i:j].replace('const int N = 1000;', 'const int N = 2;').replace('const int kSize = 1000;', 'const int kSize = 8;') + s[j:]
open(f, 'w').write(s)
P
# WBM DeregistrationReclaimsRegistryState 1000 rounds -> 4; LargeFlushInitiatorRegistry 10000 DBs -> 8
F=memtable/write_buffer_manager_test.cc
python3 - $F <<'P'
import sys
f = sys.argv[1]; s = open(f).read()
for name, old, new in (('DeregistrationReclaimsRegistryState)', 'for (size_t i = 0; i < 1000; ++i)', 'for (size_t i = 0; i < 4; ++i)'),
                       ('LargeFlushInitiatorRegistry)', 'constexpr size_t kNumDBs = 10000;', 'constexpr size_t kNumDBs = 8;')):
    i = s.index(name); j = s.index('\nTEST', i)
    s = s[:i] + s[i:j].replace(old, new) + s[j:]
open(f, 'w').write(s)
P
git diff > /home/bdemsky/mc/benchmarks/scripts/rocksdb/reduce_sizes.diff
