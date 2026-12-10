#!/bin/bash
# Protocol (a) size reduction only (counts of frames/iterations/threads); idempotent.
# Diff against the pinned SHA: reduce_sizes.diff
set -e
S=/home/bdemsky/mc/benchmarks/src/duckstation/src
sed -i 's/static constexpr u32 TOTAL_FRAMES = 1u << 21;/static constexpr u32 TOTAL_FRAMES = 1u << 12;/' $S/util-tests/core_audio_stream_tests.cpp
sed -i 's/for (u32 iteration = 0; iteration < 2000; iteration++)/for (u32 iteration = 0; iteration < 100; iteration++)/' $S/util-tests/core_audio_stream_tests.cpp
sed -i 's/static constexpr u32 NUM_THREADS = 4;/static constexpr u32 NUM_THREADS = 2;/; s/static constexpr u32 NUM_INCREMENTS = 10000;/static constexpr u32 NUM_INCREMENTS = 50;/' $S/common-tests/threading_tests.cpp
cd $S/.. && git diff -- src/util-tests src/common-tests > /home/bdemsky/mc/benchmarks/scripts/duckstation/reduce_sizes.diff
