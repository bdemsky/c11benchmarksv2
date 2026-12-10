#!/bin/bash
# bin/dk scripts/qgc/glibhb/build.sh ; run: C11TESTER="-v1 -x50" bin/dk ./asyncqueue
cd "$(dirname "$0")"
/home/bdemsky/mc/benchmarks/bin/cc -g -O1 asyncqueue.c -o asyncqueue $(pkg-config --cflags --libs glib-2.0)
