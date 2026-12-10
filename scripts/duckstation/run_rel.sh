#!/bin/bash
# The Threading::Mutex tests again on the instrumented Release build (DebugAssert off; T1)
cd /home/bdemsky/mc/benchmarks/scripts/duckstation
mkdir -p logs/r1209rel
for t in ThreadingMutex.TryLock ThreadingMutex.MutualExclusion ThreadingConditionVariable.NotifyOneAndPredicateWait ThreadingConditionVariable.NotifyAll; do
  ./run.sh c11rel common-tests $t 500 1800 > logs/r1209rel/$t.txt 2>&1
done
