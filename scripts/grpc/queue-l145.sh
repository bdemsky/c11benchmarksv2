#!/bin/bash
# Sequential build queue for L1/L4/L5 (one -j6 build at a time).
B=/home/bdemsky/mc/benchmarks
while pgrep -f "scripts/rocksdb/build.sh c11" >/dev/null; do sleep 30; done
$B/bin/dk $B/scripts/grpc/build.sh native party_mpsc_test memory_quota_stress_test channelz_test completion_queue_threading_test > $B/scripts/grpc/logs/build-native.txt 2>&1; echo "grpc native exit $?"
$B/bin/dk $B/scripts/mooncake/build.sh native storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test > $B/scripts/mooncake/logs/build-native.txt 2>&1; echo "mooncake native exit $?"
$B/bin/dk $B/scripts/grpc/build.sh c11 party_mpsc_test memory_quota_stress_test channelz_test completion_queue_threading_test > $B/scripts/grpc/logs/build-c11.txt 2>&1; echo "grpc c11 exit $?"
$B/bin/dk $B/scripts/mooncake/build.sh c11 storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test > $B/scripts/mooncake/logs/build-c11.txt 2>&1; echo "mooncake c11 exit $?"
