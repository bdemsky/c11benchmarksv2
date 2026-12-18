#!/bin/bash
# Write the GStreamer plugin registry used by run-c11glib.sh with GST_PREFIX set
# (deps/gst-c11/c11/registry.bin).  Run on the host, after gst-build.sh native and c11:
#   scripts/qgc/gst-registry.sh
# Why: under C11Tester, scanning the instrumented plugins inside the model (in-process,
# GST_REGISTRY_FORK=no) crashes libmodel (SIGFPE in RandomScheduler::selectWrite, see status/qgc.md
# T10), and the forked scanner cannot load them without starting a model run of its own.
# So the registry is written natively: the native build of the same plugins (same source,
# same options, same plugin list) is bind-mounted read-only over the instrumented plugin
# directory, and the native gst-inspect-1.0 scans it plus deps/gst-host/plugins.  The
# registry then names the instrumented files; runs set GST_REGISTRY_UPDATE=no, so it is
# used as is, and a plugin is loaded (under the model) only when an element of it is needed.
set -e
BENCH=/home/bdemsky/mc/benchmarks
N=$BENCH/deps/gst-c11/native
C=$BENCH/deps/gst-c11/c11
G=$BENCH/deps/gst-host
diff <(cd $N/lib/gstreamer-1.0 && ls) <(cd $C/lib/gstreamer-1.0 && ls) || { echo "native and c11 plugin sets differ"; exit 1; }
docker run --rm -i -u "$(id -u):$(id -g)" -e HOME=/tmp \
	-v /home/bdemsky/mc:/home/bdemsky/mc -v $N/lib/gstreamer-1.0:$C/lib/gstreamer-1.0:ro \
	"${DK_IMAGE:-c11bench}" env GST_REGISTRY=$C/registry.bin.tmp \
	GST_PLUGIN_SYSTEM_PATH=$C/lib/gstreamer-1.0 GST_PLUGIN_PATH=$C/lib/gstreamer-1.0:$G/plugins \
	GST_PLUGIN_SCANNER=$N/libexec/gstreamer-1.0/gst-plugin-scanner \
	LD_LIBRARY_PATH=$N/lib:$BENCH/deps/glib-c11/native/lib:$G/lib \
	$N/bin/gst-inspect-1.0 > $C/registry.txt
mv $C/registry.bin.tmp $C/registry.bin
echo "registry: $C/registry.bin ($(grep -c . $C/registry.txt) lines of gst-inspect-1.0 output in registry.txt)"
