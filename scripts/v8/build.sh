#!/bin/bash
# Usage: dk scripts/v8/build.sh native|c11 [targets...]   (JOBS default 6)
# c11 requires the native build first (build-time tools are copied from out/native).
set -e
B=/home/bdemsky/mc/benchmarks
kind=$1; shift
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
# Instrumentation exceptions for the c11 build (regexes on the source path, see status/v8.md):
# plain_skip.txt -> C11TESTER_PLAIN_SKIP. Objects of newly matching files must be deleted by hand.
if [ "$kind" = c11 ] && [ -s $B/scripts/v8/plain_skip.txt ]; then
  export C11TESTER_PLAIN_SKIP="$(grep -v '^#' $B/scripts/v8/plain_skip.txt | paste -sd'|')"
  echo "C11TESTER_PLAIN_SKIP=$C11TESTER_PLAIN_SKIP"
fi
[ -x $B/scripts/v8/tc-$kind/bin/clang ] || $B/scripts/v8/mktc.sh
[ -f $B/src/v8/v8/out/$kind/build.ninja ] || $B/scripts/v8/gen.sh $kind
ninja -C $B/src/v8/v8/out/$kind -j${JOBS:-6} "$@"
