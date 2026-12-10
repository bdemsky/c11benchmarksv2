#!/bin/bash
# GST_PLUGIN_SCANNER for the C11Tester runs (run-c11glib.sh).  GStreamer forks this
# helper to read plugin metadata and talks to it over stdin/stdout.  With the run's
# LD_LIBRARY_PATH it would load the instrumented GLib, libmodel would start a model
# run inside the scanner (banner on stdout, forked executions), and the protocol
# breaks ("External plugin loader failed"; GStreamer then loads every plugin
# in-process under the model).  Run it with the image's GLib instead; it only
# reports metadata, the plugins are loaded for real in the tested process.
exec env LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/deps/gst-host/lib \
	/usr/lib/x86_64-linux-gnu/gstreamer1.0/gstreamer-1.0/gst-plugin-scanner "$@"
