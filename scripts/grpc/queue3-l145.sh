#!/bin/bash
# Sequential build queue (one -j6 build at a time), replacing queue2 after
# its gRPC c11 step.
B=/home/bdemsky/mc/benchmarks
while pgrep -f "scripts/grpc/build.sh c11" >/dev/null; do sleep 30; done
echo "grpc c11 finished: $(tail -1 $B/scripts/grpc/logs/build-c11.txt)"
$B/bin/dk $B/scripts/mooncake/build.sh native storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test > $B/scripts/mooncake/logs/build-native.txt 2>&1; echo "mooncake native exit $?"
$B/bin/dk $B/scripts/mooncake/build.sh c11 storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test > $B/scripts/mooncake/logs/build-c11.txt 2>&1; echo "mooncake c11 exit $?"
$B/bin/dk $B/scripts/grpc/build.sh c11 completion_queue_threading_test > $B/scripts/grpc/logs/build-c11-cq.txt 2>&1; echo "grpc c11 cq exit $?"
