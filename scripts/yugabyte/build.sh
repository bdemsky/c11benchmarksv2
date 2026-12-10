#!/bin/bash
# Usage (host): scripts/yugabyte/build.sh native|c11 [targets...]
# Runs yb_build.sh inside the c11bench image via scripts/yugabyte/dk-yb.
#   native: build/<type>-clang21-dynamic-ninja        (clang-21)
#   c11:    ../yugabyte__build/<type>-clang21-dynamic-ninja (bin/cc, bin/c++ = clang-21+CDSPass+libmodel)
# <type> = $YB_BUILD_TYPE, default release (debug DCHECKs abort on the stale
# reads caused by inline-asm atomics, see status/yugabyte.md T1); --no-tcmalloc.
# Rerunnable; JOBS (default 6).
set -e
B=/home/bdemsky/mc/benchmarks
kind=$1; shift
T=()
for t in "$@"; do T+=(--target "$t"); done
if [ "$kind" = c11 ]; then
  CCS="YB_RESOLVED_C_COMPILER=$B/bin/cc YB_RESOLVED_CXX_COMPILER=$B/bin/c++ YB_USE_EXTERNAL_BUILD_ROOT=1"
else
  CCS="YB_RESOLVED_C_COMPILER=/usr/bin/clang-21 YB_RESOLVED_CXX_COMPILER=/usr/bin/clang++-21"
fi
cd $B/src/yugabyte
exec $B/scripts/yugabyte/dk-yb bash -c "source $B/scripts/yugabyte/env.sh; export $CCS; ./yb_build.sh ${YB_BUILD_TYPE:-release} --clang21 --with-tests --no-java --no-tcmalloc ${YB_EXTRA:-} -j${JOBS:-6} ${T[*]}"
