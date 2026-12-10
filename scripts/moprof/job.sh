#!/bin/bash
# Usage (host): job.sh NAME old|new
# Runs one medium-tier workload under the profiling libmodel (lib-prof-old or
# lib-prof-new) with C11TESTER_MOPROF=1; log: logs/NAME-VARIANT.log.
# Every docker run uses scripts/halide/dkm (bin/dk + --init + 16g cap).
B=/home/bdemsky/mc/benchmarks
name=$1 v=$2
L=$B/lib-prof-$v
LOG=$B/scripts/moprof/logs/$name-$v.log
DKM=$B/scripts/halide/dkm
E="env LD_LIBRARY_PATH=$L C11TESTER_MOPROF=1"
s=$(date +%s.%N)
case $name in
halide-lw3)   cd $B/scripts/halide; timeout 1800 $DKM $E C11TESTER=-x100 bin/thread_pool_lost_wakeup ;;
halide-lw40)  cd $B/scripts/halide; timeout 3600 $DKM $E C11TESTER=-x10 bin/lost_wakeup40 ;;
halide-ka)    cd $B/scripts/halide; timeout 3600 $DKM $E C11TESTER=-x5 HL_NUM_THREADS=4 bin/keep_awake_small ;;
tracy-client) cd $B/scripts/tracy; timeout 1800 $DKM bash -c "
    rm -f /tmp/stop; (while [ ! -f /tmp/stop ]; do ../../src/tracy/build/capture-native/tracy-capture -o /tmp/cap.tracy -a 127.0.0.1 -f >/dev/null 2>&1; done) &
    sleep 0.3
    $E C11TESTER='-v1 -x100' ./test_small.c11; echo rc=\$?
    touch /tmp/stop; sleep 0.5; p=\$(pidof tracy-capture) && kill \$p; true" ;;
tracy-capture) cd $B/scripts/tracy; timeout 1800 $DKM bash -c "
    (while [ ! -f /tmp/stop ]; do timeout 20 ./test_small_i10.native >/dev/null 2>&1; done) &
    sleep 0.3
    $E C11TESTER='-v1 -x100' ../../src/tracy/build/capture-c11/tracy-capture -o /tmp/c11cap.tracy -a 127.0.0.1 -f; echo rc=\$?
    touch /tmp/stop" ;;
brpc-pool)   cd $B/src/brpc/build-c11/test; timeout 1800 $DKM $E C11TESTER='-v2 -x100' ./test_butil --gtest_filter=ResourcePoolTest.get_and_return_int_multiple_threads ;;
brpc-sock)   cd $B/src/brpc/build-c11/test; timeout 1800 $DKM $E C11TESTER='-v2 -x100' ./brpc_socket_unittest --gtest_filter=SocketTest.multi_threaded_write ;;
brpc-eq)     cd $B/src/brpc/build-c11/test; timeout 1800 $DKM $E C11TESTER='-v2 -x100' ./bthread_execution_queue_unittest --gtest_filter=ExecutionQueueTest.single_thread ;;
katago) cd $B/src/katago/cpp
    O="numSearchThreads=2,maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1"
    timeout 3600 $DKM bash -c "for i in \$(seq 20); do
      $E C11TESTER='-x1 -v1' timeout 300 ./build-c11e/katago gtp -model tests/models/b1c6nbt.bin.gz -config configs/gtp_example.cfg -override-config $O < $B/scripts/katago/out/gtp.in; echo \"proc \$i rc=\$?\"; done" ;;
fastllm-numas) cd $B/src/fastllm/build-c11; timeout 1800 $DKM $E C11TESTER='-v2 -x50' FT_NUMAS=1 FT_THREADS=4 ./numas_gguf_fallback_test ;;
fastllm-pool)  cd $B/src/fastllm/build-c11; timeout 1800 $DKM $E C11TESTER='-v2 -x100' FT_NUMAS=1 FT_THREADS=4 ./alive_thread_pool_test ;;
blink) cd $B/scripts/blink; timeout 1800 $DKM $E C11TESTER='-v1 -x100' ../../src/blink/o//blink/blink lock_test_small.elf ;;
lg-payload) cd $B/scripts/lookingglass/build-c11; timeout 1800 $DKM $E C11TESTER='-x100' ./frame-timing-tests payload-gate ;;
lg-audio)   cd $B/scripts/lookingglass/build-c11; timeout 1800 $DKM $E C11TESTER='-x100' ./audio-tests quiesce ;;
*) echo "unknown $name"; exit 2 ;;
esac > $LOG 2>&1
rc=$?
echo "JOBEND rc=$rc wall=$(echo "$(date +%s.%N) - $s" | bc)" >> $LOG
echo "$name-$v rc=$rc"
