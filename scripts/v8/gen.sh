#!/bin/bash
# Usage: dk scripts/v8/gen.sh native|c11   -> src/v8/v8/out/<kind>
set -e
B=/home/bdemsky/mc/benchmarks
V=$B/src/v8/v8
kind=$1
if [ "$kind" = c11 ]; then CB=$B/scripts/v8/tc-c11; else CB=$B/scripts/v8/tc-native; fi
ARGS="$(cat $B/scripts/v8/gnargs-common.txt) clang_base_path=\"$CB\" $GN_EXTRA"
mkdir -p $V/out/$kind
echo "$ARGS" > $V/out/$kind/args.gn
cd $V && buildtools/linux64/gn gen out/$kind
