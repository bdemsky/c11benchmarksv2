#!/bin/bash
# First Mooncake C11Tester campaign (host side).
cd /home/bdemsky/mc/benchmarks
S=scripts/mooncake
$S/run_cases.sh mooncake-store/tests/storage_backend_test 100 1800 $S/logs/sb100 $(cat $S/sb_cases.txt)
$S/run_cases.sh mooncake-transfer-engine/tests/multi_transport_batch_test 50 1800 $S/logs/mt50 $(cat $S/multi_transport_batch_cases.txt)
$S/run_cases.sh mooncake-transfer-engine/tests/worker_pool_rail_state_test 50 1800 $S/logs/wp50 $(cat $S/worker_pool_rail_state_cases.txt)
$S/run_cases.sh mooncake-store/tests/hot_standby_service_test 20 1800 $S/logs/hs20 $(cat $S/hot_standby_service_cases.txt)
