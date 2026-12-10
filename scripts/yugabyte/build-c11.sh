#!/bin/bash
# Instrumented YB build of the given test targets (host script; rerunnable).
# Build-time code generators (protoc plugins, bfql/bfpg codegen) would run
# under libmodel when built instrumented (they start a thread, C11Tester then
# prints its banner on stdout, which breaks the protoc plugin protocol), so
# each is built natively in the native tree and copied over the instrumented
# one (newer mtime: ninja keeps it) before anything uses it.
set -e
B=/home/bdemsky/mc/benchmarks
TOOLS="protoc-gen-insertions protoc-gen-yrpc bfql_codegen bfpg_codegen"
N=$B/src/yugabyte/build/${YB_BUILD_TYPE:-release}-clang21-dynamic-ninja
C=$B/src/yugabyte__build/${YB_BUILD_TYPE:-release}-clang21-dynamic-ninja
$B/scripts/yugabyte/build.sh native $TOOLS
# A changed library makes ninja relink the instrumented tools, and the next proto
# step then fails. So: build, overwrite the tools with the native binaries, retry.
set +e
for attempt in 1 2 3 4; do
  for t in $TOOLS; do [ -f $C/bin/$t ] && ! cmp -s $N/bin/$t $C/bin/$t && { cp -f $N/bin/$t $C/bin/$t; touch $C/bin/$t; }; done
  $B/scripts/yugabyte/build.sh c11 "$@" && exit 0
  echo "build-c11.sh: attempt $attempt failed, re-copying native tools"
done
exit 1
