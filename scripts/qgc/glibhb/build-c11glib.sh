#!/bin/bash
# asyncqueue against the instrumented GLib (deps/glib-c11/c11, scripts/qgc/glib-build.sh).
#   bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... scripts/qgc/glibhb/build-c11glib.sh
# run: C11TESTER="-v1 -x50" bin/dk ./asyncqueue.c11glib   (RUNPATH: libmodel, then the GLib)
# asyncqueue.sysglib: same tools, system GLib (the T7 baseline).
cd "$(dirname "$0")"
GL=/home/bdemsky/mc/benchmarks/deps/glib-c11/c11
: "${CDSPASS_PLUGIN:?}" "${C11TESTER_DIR:?}"; export CDSPASS_PLUGIN C11TESTER_DIR
CC=/home/bdemsky/mc/benchmarks/bin/cc
$CC -g -O1 asyncqueue.c -o asyncqueue.c11glib $(PKG_CONFIG_PATH=$GL/lib/pkgconfig pkg-config --cflags --libs glib-2.0) -Wl,-rpath,$GL/lib
$CC -g -O1 asyncqueue.c -o asyncqueue.sysglib $(pkg-config --cflags --libs glib-2.0)
# condspurious: spurious g_cond_wait wakeups; run: C11TESTER="-v1 -x100" bin/dk ./condspurious | grep -c '^early'
$CC -g -O1 condspurious.c -o condspurious $(PKG_CONFIG_PATH=$GL/lib/pkgconfig pkg-config --cflags --libs glib-2.0) -Wl,-rpath,$GL/lib
clang-21 -g -O1 condspurious.c -o condspurious.native $(pkg-config --cflags --libs glib-2.0) -pthread
