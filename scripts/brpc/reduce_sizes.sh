#!/bin/bash
# Size reduction (protocol 2.6(a)) of the brpc resource/object pool unit tests.
# Only thread counts and iteration counts change.  Idempotent on a clean tree.
set -e
cd /home/bdemsky/mc/benchmarks/src/brpc/test
for f in resource_pool_unittest.cpp object_pool_unittest.cpp; do
  # get_and_return_int: N 100000 -> 300 (> one 256-item free chunk), 5 rounds -> 2
  # new_and_delete_int: N 100000 -> 50, 3 rounds -> 1 (plain new/delete, not the pool)
  awk '
    /^void\* get_and_return_int/ {fn="g"} /^void\* new_and_delete_int/ {fn="n"}
    /^TEST_F/ {fn=""}
    fn=="g" && /const size_t N = 100000;/ {sub(/100000/,"300")}
    fn=="g" && /for \(int j = 0; j < 5; \+\+j\)/ {sub(/j < 5/,"j < 2")}
    fn=="n" && /const size_t N = 100000;/ {sub(/100000/,"50")}
    fn=="n" && /for \(int j = 0; j < 3; \+\+j\)/ {sub(/j < 3/,"j < 1")}
    {print}' $f > $f.tmp && mv $f.tmp $f
  # 16 + 16 threads -> 2 + 2
  sed -i 's/pthread_t tid\[16\];/pthread_t tid[2];/; s/pthread_t tid2\[16\];/pthread_t tid2[2];/' $f
done
# describe_while_creating_objects: 100000 objects -> 300
sed -i 's/const size_t kDescribeRaceObjectCount = 100000;/const size_t kDescribeRaceObjectCount = 300;/' object_pool_unittest.cpp
# concurrent_borrow_return_and_process: 4 workers x 1000 rounds -> 2 x 3
sed -i '/TEST_F(ObjectPoolIdleTest, concurrent_borrow_return_and_process)/,/^}/{s/for (int i = 0; i < 4; ++i) {/for (int i = 0; i < 2; ++i) {/; s/for (int j = 0; j < 1000; ++j) {/for (int j = 0; j < 3; ++j) {/}' object_pool_unittest.cpp
# brpc_socket_unittest multi_threaded_write: 8 writer threads x 20000 writes -> 2 x 20
# (unreduced it trips the test's own 2-second wall-clock "Wait too long!" LOG(FATAL))
sed -i '/TEST_F(SocketTest, multi_threaded_write) {/,/^}/{s/const size_t REP = 20000;/const size_t REP = 20;/; s/pthread_t th\[8\];/pthread_t th[2];/}' brpc_socket_unittest.cpp
