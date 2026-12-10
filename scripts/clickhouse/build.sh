#!/bin/bash
# Usage: bin/dk scripts/clickhouse/build.sh c11|native [ninja targets...]
# Rerunnable: configures once per build dir, then ninja.  JOBS (default 6).
# The c11 build uses lib-next unless C11TESTER_DIR/CDSPASS_PLUGIN are set.
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/clickhouse
kind=$1; shift
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
if [ "$kind" = c11 ]; then
  # ClickHouse's own memcpy/memmove/memset (llvm-libc, string/*.cpp) is built from
  # __builtin_memcpy_inline; CDSPass turns those into memcpy calls -> infinite
  # recursion (tool problem T1, repro scripts/clickhouse/repro/memcpy_inline.cc).
  # These files have no synchronization; built without instrumentation.
  # (until lib-next 5a65185: C11TESTER_NATIVE=contrib/libllvmlibc-cmake/string/ was needed, T1 fixed)
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++ -DCMAKE_ASM_COMPILER=clang-21"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 -DCMAKE_ASM_COMPILER=clang-21"
fi
# Source overrides (idempotent):
#  * ClickHouse requires clang >= 22 (cmake/tools.cmake); the image has clang-21.
sed -i 's/^set (CLANG_MINIMUM_VERSION 22)$/set (CLANG_MINIMUM_VERSION 21)  # c11tester bring-up: clang-21/' $S/cmake/tools.cmake
#  * src/CMakeLists.txt includes scripts/clickhouse/c11-targets.cmake (narrow gtest target)
grep -q c11-targets.cmake $S/src/CMakeLists.txt || echo 'include (/home/bdemsky/mc/benchmarks/scripts/clickhouse/c11-targets.cmake)  # c11tester bring-up' >> $S/src/CMakeLists.txt
#  * src/Common/ThreadFuzzer.cpp defines pthread_mutex_lock/unlock in the executable and
#    forwards to glibc's internal __pthread_mutex_lock: that bypasses libmodel's mutex
#    model entirely (real kernel blocking -> model hang).  Wrappers off (like TSan builds).
sed -i 's/^    #define THREAD_FUZZER_WRAP_PTHREAD 1$/    #define THREAD_FUZZER_WRAP_PTHREAD 0  \/\/ c11tester bring-up: keep pthread_mutex_* modelled/' $S/src/Common/ThreadFuzzer.cpp
mkdir -p $S/build-$kind; cd $S/build-$kind
# Overrides vs. the official build (bundled libc++ from contrib/llvm-project is kept):
#  * clang-21 (+ CDSPass for c11) instead of clang >= 22, lld-21 found by name
#  * DISABLE_HERMETIC_BUILD=ON: no contrib/sysroot toolchain file (system glibc);
#    PreLoad.cmake forbids CMAKE_*_FLAGS, so no extra flags are passed
#  * ENABLE_LIBRARIES=OFF: optional contribs off (only core contribs built)
#  * ENABLE_JEMALLOC=OFF (system malloc, which libmodel intercepts)
#  * GLIBC_COMPATIBILITY=OFF (no glibc shims / own memcpy), ENABLE_RUST=OFF
#  * ENABLE_XRAY=OFF, WERROR=OFF (clang-21 warnings), ENABLE_EMBEDDED_COMPILER=OFF
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DDISABLE_HERMETIC_BUILD=ON \
  -DENABLE_LIBRARIES=OFF -DENABLE_TESTS=ON -DENABLE_JEMALLOC=OFF \
  -DGLIBC_COMPATIBILITY=OFF -DENABLE_RUST=OFF -DENABLE_XRAY=OFF -DWERROR=OFF \
  -DENABLE_EMBEDDED_COMPILER=OFF -DENABLE_UTILS=OFF -DPARALLEL_LINK_JOBS=2 \
  -DCOMPRESS_DEBUG_SECTIONS=OFF -DCOMPILER_CACHE=disabled $S
ninja -j${JOBS:-6} "$@"
