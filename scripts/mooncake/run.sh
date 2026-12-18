#!/bin/bash
# Run one Mooncake gtest case natively or under C11Tester (randomized execution mode).
#   run.sh native|c11 BINARY 'Suite.Case' EXECS TIMEOUT [extra C11TESTER flags]
# Runs in a memory-capped container (scripts/mooncake/dkm, DK_MEM, default 16g)
# with a fresh TEST_TMPDIR.  c11 uses the lib-next runtime (LD_LIBRARY_PATH)
# and prints the libmodel.so that ldd resolves.
# c11 runs also preload rwlock_np_shim.so (workaround for T6, see status/mooncake.md).
# c11 runs preload munmap_shim.so (workaround for tool problem T2, stale model
# state after munmap); NOSHIM=1 disables it.  GETTID_SHIM=1 also preloads
# gettid_shim.so (tool problem T3, gettid() shared between model threads).
B=/home/bdemsky/mc/benchmarks
MODE=$1 BIN=$2 CASE=$3 N=${4:-10} TO=${5:-600}; shift 5
EXTRA="$*"
LIB=${C11TESTER_DIR:-$B/lib-next}
D=$B/src/mooncake/build-$MODE
TMPD=/tmp/mc-$$
PRE="export LD_PRELOAD=$B/scripts/mooncake/rwlock_np_shim.so:$B/scripts/rocksdb/munmap_shim.so${GETTID_SHIM:+:$B/scripts/rocksdb/gettid_shim.so};"; [ -n "$NOSHIM" ] && PRE=""
if [ "$MODE" = native ]; then
  exec $B/scripts/mooncake/dkm bash -c "mkdir -p $TMPD; export TEST_TMPDIR=$TMPD; cd $D/$(dirname $BIN); TIMEFORMAT='wall %R s'; time timeout $TO ./$(basename $BIN) --gtest_filter='$CASE'"
fi
exec $B/scripts/mooncake/dkm bash -c "mkdir -p $TMPD; export TEST_TMPDIR=$TMPD LD_LIBRARY_PATH=$LIB; cd $D/$(dirname $BIN); ldd ./$(basename $BIN) | grep libmodel; export C11TESTER='-v1 -x$N $EXTRA'; $PRE TIMEFORMAT='wall %R s'; time timeout $TO ./$(basename $BIN) --gtest_filter='$CASE'"
