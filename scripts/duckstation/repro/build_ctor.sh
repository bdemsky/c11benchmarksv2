#!/bin/bash
# run under bin/dk from this directory
set -e
B=/home/bdemsky/mc/benchmarks
clang-21 -g -shared -fPIC libctor.c -o libctor.so
C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so $B/bin/cc -g ctor_main.c -L. -lctor -Wl,-rpath,$PWD -o ctor_main
C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so $B/bin/cc -g curl_main.c -lcurl -o curl_main
