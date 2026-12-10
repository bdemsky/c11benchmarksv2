#!/bin/bash
# Batch of C11Tester runs used for the status file (logs in $L/)
cd /home/bdemsky/mc/benchmarks/scripts/duckstation
L=${L:-logs/r1209}; mkdir -p $L
N=${N:-1000}
./run.sh c11 util-tests CoreAudioStreamTest.ThreadedOutputMatchesInput $N 3600 > $L/tomi.txt 2>&1
./run.sh c11 util-tests CoreAudioStreamTest.ThreadedControlCalls $N 3600 > $L/tcc.txt 2>&1
for t in ThreadingMutex.TryLock ThreadingMutex.MutualExclusion ThreadingSharedMutex.TryLock ThreadingSharedMutex.MutualExclusion ThreadingSharedLockGuard.LocksSharedAndUnlocksOnDestruction ThreadingConditionVariable.NotifyOneAndPredicateWait ThreadingConditionVariable.NotifyAll ThreadingKernelSemaphore.PostWaitAndTryWait; do
  ./run.sh c11 common-tests $t ${NC:-200} 1800 > $L/$t.txt 2>&1
done
