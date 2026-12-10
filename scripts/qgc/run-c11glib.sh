#!/bin/bash
# Run one QGC unit-test suite (build-c11) under C11Tester with the instrumented GLib
# (scripts/qgc/glib-build.sh) and, if GST_PREFIX is set, the instrumented GStreamer
# (scripts/qgc/gst-build.sh).  No poll shim: the libmodel in C11TESTER_DIR must model
# poll/ppoll (T4).
#   scripts/qgc/run-c11glib.sh <Suite> [shard i/n] [timeout-seconds]
# Environment:
#   C11TESTER      e.g. "-x1"
#   C11TESTER_DIR  libmodel.so to load (default /home/bdemsky/mc/c11tester).  Qt and QGC
#                  have RUNPATH .../c11tester; LD_LIBRARY_PATH puts this one first.
#   GLIB_PREFIX    default deps/glib-c11/c11; "system" for the image's GLib
#   GST_PREFIX     unset: the image's GStreamer; else e.g. deps/gst-c11/c11
#   MEM            container memory cap, swap included (default 40g)
#   QGC_PRELOAD    LD_PRELOAD for the run (e.g. the old pollrepro/pollshim.so, for a
#                  libmodel without the poll model)
#   QGC_ENV        extra VAR=value words for the tested process (e.g. G_DEBUG=fatal-criticals)
#   DK_CIDFILE     docker --cidfile (c11glib-batch.sh reads the container's memory.peak)
#   LD_DEBUG_LIBS  set to 1 to log library loading (LD_DEBUG=libs) to stderr
# The container runs with --memory=$MEM, so a runaway execution is OOM-killed (rc 137).
SUITE=$1; SHARD=$2; T=${3:-900}
BENCH=/home/bdemsky/mc/benchmarks
BIN=$BENCH/src/qgc/build-c11/Debug/QGroundControl
G=$BENCH/deps/gst-host
C11TESTER_DIR=${C11TESTER_DIR:-/home/bdemsky/mc/c11tester}
GLIB_PREFIX=${GLIB_PREFIX:-$BENCH/deps/glib-c11/c11}
LP=$C11TESTER_DIR
PLUG=$G/plugins
SYSPLUG=/usr/lib/x86_64-linux-gnu/gstreamer-1.0
if [ -n "$GST_PREFIX" ]; then
	LP=$LP:$GST_PREFIX/lib
	# instrumented core/base plugins first; the host's (uninstrumented) plugins for
	# the rest.  GStreamer keeps the first plugin of a given name it finds.
	PLUG=$GST_PREFIX/lib/gstreamer-1.0:$PLUG
	SYSPLUG=$GST_PREFIX/lib/gstreamer-1.0
	# No plugin scanning under the model: the forked native scanner cannot load
	# instrumented plugins (their init code would start a model run in the scanner), and
	# an in-process scan crashes libmodel (T10).  Use the registry written natively by
	# scripts/qgc/gst-registry.sh, as is.
	REG="GST_REGISTRY=$GST_PREFIX/registry.bin GST_REGISTRY_UPDATE=no"
	[ -f $GST_PREFIX/registry.bin ] || { echo "run scripts/qgc/gst-registry.sh first"; exit 1; }
fi
[ "$GLIB_PREFIX" != system ] && LP=$LP:$GLIB_PREFIX/lib
LP=$LP:$G/lib
ARGS=(--unittest:$SUITE)
[ -n "$SHARD" ] && ARGS+=(--unittest-shard:$SHARD)
cd $BENCH/src/qgc/build-c11
exec docker run --rm -i -u "$(id -u):$(id -g)" -e HOME=/tmp/qgc-home-c11 -e C11TESTER \
	-e PATH="$BENCH/bin:/usr/local/bin:/usr/bin:/bin" -v /home/bdemsky/mc:/home/bdemsky/mc -w "$PWD" \
	--memory=${MEM:-40g} --memory-swap=${MEM:-40g} ${DK_CIDFILE:+--cidfile $DK_CIDFILE} \
	--cap-add SYS_PTRACE --security-opt seccomp=unconfined --ulimit core=0 "${DK_IMAGE:-c11bench}" \
	env QT_QPA_PLATFORM=offscreen GST_PLUGIN_PATH=$PLUG GST_PLUGIN_SYSTEM_PATH=$SYSPLUG \
	GST_PLUGIN_SCANNER=${GST_SCANNER:-$BENCH/scripts/qgc/gst-scanner-native.sh} $REG \
	LD_LIBRARY_PATH=$LP XDG_RUNTIME_DIR=/tmp ${LD_DEBUG_LIBS:+LD_DEBUG=libs} ${QGC_PRELOAD:+LD_PRELOAD=$QGC_PRELOAD} $QGC_ENV \
	timeout -s KILL $T $BIN "${ARGS[@]}"
