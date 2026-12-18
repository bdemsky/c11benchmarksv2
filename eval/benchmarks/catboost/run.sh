#!/bin/bash
# Run one catboost workload (inside the container, from anywhere):
#   run.sh BUILD WORKLOAD          C11TESTER options come from the environment
# BUILD is the build directory (build-c11 or build-native).
B=$1 w=$2; shift 2
case $w in
  lfqueue)  set -- $B/util/thread/ut/util-thread-ut +TLockFreeQueueTests ;;
  lfstack)  set -- $B/util/thread/ut/util-thread-ut +TLockFreeStackTests ;;
  future)   set -- $B/c11-future-ut +TFutureMultiThreadedTest +Async ;;
  cq-mm)    set -- $B/c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TManyManyQueue/2/2/8/' --benchmark_min_time=1x ;;
  cq-11s)   set -- $B/c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TOneOneQueue_String/1/1/8/' --benchmark_min_time=1x ;;
  cq-m1)    set -- $B/c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TManyOneQueue_4/2/1/8/' --benchmark_min_time=1x ;;
  lfq-mpmc) set -- $B/c11-chunk_queue-bench '--benchmark_filter=^BM_LF_TLockFreeQueue/2/2/8/' --benchmark_min_time=1x ;;
  *) echo "unknown workload $w (lfqueue lfstack future cq-mm cq-11s cq-m1 lfq-mpmc)"; exit 2 ;;
esac
exec "$@"
