#!/bin/bash
# Protocol option (a): size reduction only (thread counts, balls, run time)
# in tests/Scheduler/ThreadPoolPerfTest.cpp. Idempotent: resets the file first.
set -e
S=/home/bdemsky/mc/benchmarks/src/arangodb
F=tests/Scheduler/ThreadPoolPerfTest.cpp
cd $S
git checkout -- $F
# spawn_work: threads 1,5,11,19 -> 1,4 (SupervisedScheduler asserts below 4); 5 s -> 50 ms
sed -i 's/spawnWorkTest<TypeParam>(5);/spawnWorkTest<TypeParam>(4);/; /spawnWorkTest<TypeParam>(11);/d; /spawnWorkTest<TypeParam>(19);/d' $F
sed -i 's/std::this_thread::sleep_for(std::chrono::seconds{5});/std::this_thread::sleep_for(std::chrono::milliseconds{50});/' $F
# ping-pong: threads {1,5,13,41,67} -> {1,4}; balls {1,4,8,16,64,128,256} -> {1,4}; 2 s -> 20 ms
sed -i 's/std::array<unsigned, 5> threads = {1, 5, 13, 41, 67};/std::array<unsigned, 2> threads = {1, 4};/' $F
sed -i 's/std::array<unsigned, 7> balls = {1, 4, 8, 16, 64, 128, 256};/std::array<unsigned, 2> balls = {1, 4};/' $F
sed -i 's/std::this_thread::sleep_for(std::chrono::seconds{2});/std::this_thread::sleep_for(std::chrono::milliseconds{20});/' $F
git diff $F > /home/bdemsky/mc/benchmarks/scripts/arangodb/reduce_sizes.diff
# Build fixes (the test does not compile at the pinned SHA; not size changes):
# SupervisedScheduler's ctor gained a basics::SharedPRNG& parameter (same member as in
# tests/Cluster/RebootTrackerTest.cpp), and an int->uint64 narrowing in a braced init.
python3 - <<'PY'
p='tests/Scheduler/ThreadPoolPerfTest.cpp'; s=open(p).read()
a='                  std::make_shared<SchedulerMetrics>(*metricsFeature)) {'
assert a in s
s=s.replace(a,'                  std::make_shared<SchedulerMetrics>(*metricsFeature),\n                  sharedPRNG) {',1)
b='  SupervisedScheduler scheduler;'
assert b in s
s=s.replace(b,'  basics::SharedPRNG sharedPRNG;\n'+b,1)
c='std::mt19937_64{ping + id * 123456789}()'
assert c in s
s=s.replace(c,'std::mt19937_64{static_cast<std::uint64_t>(ping + id * 123456789)}()',1)
open(p,'w').write(s)
PY
grep -q '#include "Basics/SharedPRNG.h"' $F || sed -i '0,/#include "Scheduler\/SupervisedScheduler.h"/s//#include "Basics\/SharedPRNG.h"\n#include "Scheduler\/SupervisedScheduler.h"/' $F
git diff $F > /home/bdemsky/mc/benchmarks/scripts/arangodb/reduce_sizes.diff
