#!/bin/bash
# Sequential build queue (one -j6 build at a time).
B=/home/bdemsky/mc/benchmarks
T="storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test"
$B/bin/dk $B/scripts/mooncake/build.sh native $T > $B/scripts/mooncake/logs/build-native.txt 2>&1; rc=$?; echo "mooncake native exit $rc"; [ $rc = 0 ] || exit 1
$B/bin/dk $B/scripts/mooncake/build.sh c11 $T > $B/scripts/mooncake/logs/build-c11.txt 2>&1; echo "mooncake c11 exit $?"
$B/bin/dk $B/scripts/grpc/build.sh c11 completion_queue_threading_test > $B/scripts/grpc/logs/build-c11-cq.txt 2>&1; echo "grpc c11 cq exit $?"
