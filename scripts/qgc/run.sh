#!/bin/bash
# Run one QGC unit-test suite (optionally one shard) natively or under C11Tester.
#   scripts/qgc/run.sh native|c11 <Suite> [shard i/n] [timeout-seconds]
# Environment: C11TESTER (e.g. "-x50"), passed through bin/dk.
# Offscreen platform; GStreamer plugins vendored from the host (deps/gst-host);
# QT_NO_GLIB=1 is NOT set (QGC/GStreamer use GLib anyway).
V=$1; SUITE=$2; SHARD=$3; T=${4:-600}
BENCH=/home/bdemsky/mc/benchmarks
BIN=$BENCH/src/qgc/build-$V/Debug/QGroundControl
G=$BENCH/deps/gst-host
ARGS=(--unittest:$SUITE)
[ -n "$SHARD" ] && ARGS+=(--unittest-shard:$SHARD)
mkdir -p /tmp/qgc-run-$V
cd $BENCH/src/qgc/build-$V
exec $BENCH/bin/dk env QT_QPA_PLATFORM=offscreen GST_PLUGIN_PATH=$G/plugins LD_LIBRARY_PATH=$G/lib \
	HOME=/tmp/qgc-home-$V XDG_RUNTIME_DIR=/tmp ${QGC_PRELOAD:+LD_PRELOAD=$QGC_PRELOAD} \
	timeout -s KILL $T $BIN "${ARGS[@]}"
