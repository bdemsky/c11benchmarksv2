#!/bin/bash
# The C11Tester campaign recorded in status/qgc.md: each spec run REPS times with -x1
# (each run is one execution after the snapshot; a runaway execution only costs that run).
cd /home/bdemsky/mc/benchmarks
REPS=${REPS:-5}   # the recorded campaign: 5 reps for the first five specs, 2 for the last two (run by hand)
for spec in StreamWatchdogTest LogManagerTest GstVideoReceiverComponentsTest GstHwBuffersTest \
            GstVideoReceiverRecordingTest:13/24 GstVideoReceiverRecordingTest:1/24 GstVideoReceiverPipelineTest:1/30; do
	for r in $(seq $REPS); do T=${T:-900} scripts/qgc/c11-batch.sh 1 $spec; cp scripts/qgc/logs/c11-${spec%%:*}*-x1.log scripts/qgc/logs/rep$r/ 2>/dev/null; done
done
