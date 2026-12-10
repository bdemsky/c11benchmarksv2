#!/bin/bash
# bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... [CDS_EXTRA_FLAGS=...] scripts/qgc/gsthb/build.sh
# <prog>.sysgst: instrumented GLib (deps/glib-c11/c11), the image's GStreamer.
# <prog>.c11gst: instrumented GLib and GStreamer (deps/gst-c11/c11).
# run: C11TESTER="-v1 -x50" bin/dk ./atomicqueue.sysgst   (RUNPATH selects the libraries)
cd "$(dirname "$0")"
B=/home/bdemsky/mc/benchmarks
GL=$B/deps/glib-c11/c11; GS=$B/deps/gst-c11/c11
: "${CDSPASS_PLUGIN:?}" "${C11TESTER_DIR:?}"; export CDSPASS_PLUGIN C11TESTER_DIR
for p in atomicqueue bus; do
	$B/bin/cc -g -O1 $CDS_EXTRA_FLAGS $p.c -o $p.sysgst $(PKG_CONFIG_PATH=$GL/lib/pkgconfig pkg-config --cflags --libs gstreamer-1.0) -Wl,-rpath,$GL/lib
	$B/bin/cc -g -O1 $CDS_EXTRA_FLAGS $p.c -o $p.c11gst $(PKG_CONFIG_PATH=$GS/lib/pkgconfig:$GL/lib/pkgconfig pkg-config --cflags --libs gstreamer-1.0) -Wl,-rpath,$GS/lib:$GL/lib
	clang-21 -g -O1 $p.c -o $p.native $(pkg-config --cflags --libs gstreamer-1.0) -pthread
done
