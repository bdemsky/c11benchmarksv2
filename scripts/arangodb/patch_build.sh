#!/bin/bash
# Build fixes for the community edition at the pinned SHA (see patch_build.py).
# Idempotent; only rewrites files whose content changes (keeps mtimes otherwise).
set -e
cd /home/bdemsky/mc/benchmarks/src/arangodb
FILES="arangod/Graph/algorithm-aliases.h arangod/Cluster/ClusterHotBackup.cpp arangod/Aql/ExecutionEngine.cpp arangod/Aql/Optimizer/Rule/HandleViews.cpp arangod/RestServer/ArangodServer.cpp tests/Scheduler/CMakeLists.txt"
T=$(mktemp -d); trap "rm -rf $T" EXIT
for f in $FILES; do mkdir -p $T/$(dirname $f); git show HEAD:$f > $T/$f; done
(cd $T && python3 /home/bdemsky/mc/benchmarks/scripts/arangodb/patch_build.py)
for f in $FILES; do cmp -s $T/$f $f || cp $T/$f $f; done
git diff $FILES > /home/bdemsky/mc/benchmarks/scripts/arangodb/patch_build.diff
