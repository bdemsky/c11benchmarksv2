#!/usr/bin/env python3
"""Protocol (a) size reduction for Mooncake's storage_backend_test.cpp:
only thread / iteration counts change.  Idempotent.  Run from anywhere;
writes scripts/mooncake/reduce_sizes.diff."""
import re, subprocess
S = '/home/bdemsky/mc/benchmarks/src/mooncake'
F = S + '/mooncake-store/tests/storage_backend_test.cpp'
src = open(F).read()
# (test name, old, new): replacement applied once, inside that test's body
R = [
 ('Concurrency_UniquenessAndNoDuplicates', 'const int num_threads = 4;', 'const int num_threads = 2;'),
 ('Concurrency_UniquenessAndNoDuplicates', 'const int iterations_per_thread = 1000;', 'const int iterations_per_thread = 3;'),
 ('OffsetAllocatorStorageBackend_Concurrency', 'const int num_threads = 4;', 'const int num_threads = 2;'),
 ('OffsetAllocatorStorageBackend_Concurrency', 'const int keys_per_thread = 10;', 'const int keys_per_thread = 2;'),
 ('BucketStorageBackend_ConcurrentReadsNoBlocking', 'const int num_threads = 4;', 'const int num_threads = 2;'),
 ('BucketStorageBackend_ConcurrentReadsNoBlocking', 'const int reads_per_thread = 10;', 'const int reads_per_thread = 2;'),
 ('BucketStorageBackend_DeleteBucketConcurrentReadersComplete', 'const int num_readers = 4;', 'const int num_readers = 2;'),
]
for name, old, new in R:
    i = re.search(r'TEST_F\(StorageBackendTest,\s*' + name + r'\)', src).start()
    j = src.find('\nTEST', i + 1)
    body = src[i:j]
    if old in body:
        body = body.replace(old, new, 1)
    elif new not in body:
        raise SystemExit('not found: %s %s' % (name, old))
    src = src[:i] + body + src[j:]
open(F, 'w').write(src)
d = subprocess.run(['git', '-C', S, 'diff'], capture_output=True, text=True).stdout
open('/home/bdemsky/mc/benchmarks/scripts/mooncake/reduce_sizes.diff', 'w').write(d)
print(d)
