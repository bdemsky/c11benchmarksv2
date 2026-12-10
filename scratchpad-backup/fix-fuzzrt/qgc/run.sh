#!/bin/bash
# run.sh <libdir> <Suite> <shard> <timeout> <logfile>   (C11TESTER from env)
L=$1; SUITE=$2; SHARD=$3; T=$4; LOG=$(realpath -m "$5")
BENCH=/home/bdemsky/mc/benchmarks
BIN=$BENCH/src/qgc/build-c11/Debug/QGroundControl
G=$BENCH/deps/gst-host
SH=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix-fuzzrt/qgc
ARGS=(--unittest:$SUITE); [ -n "$SHARD" ] && ARGS+=(--unittest-shard:$SHARD)
cd $BENCH/src/qgc/build-c11
docker run --rm -i --memory=40g --memory-swap=40g --cpus=2 -u "$(id -u):$(id -g)" -e HOME="$HOME" -e C11TESTER -e C11DIAG \
	-e PATH="/home/bdemsky/mc/benchmarks/bin:/usr/local/bin:/usr/bin:/bin" \
	-v /home/bdemsky/mc:/home/bdemsky/mc -v /tmp/claude-1000:/tmp/claude-1000 -w "$PWD" \
	--cap-add SYS_PTRACE --security-opt seccomp=unconfined --ulimit core=0 c11bench \
	env QT_QPA_PLATFORM=offscreen GST_PLUGIN_PATH=$G/plugins LD_LIBRARY_PATH=$L:$G/lib \
	HOME=$SH/home XDG_RUNTIME_DIR=/tmp LD_PRELOAD=$BENCH/scripts/qgc/pollrepro/pollshim.so \
	timeout -s KILL $T $BIN "${ARGS[@]}" > $LOG 2>&1
echo "rc=$? " >> $LOG
