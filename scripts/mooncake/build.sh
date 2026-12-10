#!/bin/bash
# Build Mooncake test binaries (run inside bin/dk).
#   build.sh native|c11 TARGET...
# Rerunnable: configures once, then rebuilds only what changed.  For c11 the
# instrumented tree uses the lib-next runtime/plugin (override with env).
set -e
MODE=$1; shift
TARGETS=("$@")
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(storage_backend_test)
B=/home/bdemsky/mc/benchmarks
SRC=$B/src/mooncake
JOBS=${JOBS:-6}
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
case $MODE in
  native) CC=clang-21; CXX=clang++-21; BD=$SRC/build-native ;;
  c11) CC=$B/bin/cc; CXX=$B/bin/c++; BD=$SRC/build-c11 ;;
  *) echo "mode native|c11"; exit 1 ;;
esac
# FMT_CONSTEVAL=: system fmt 10.1 (header-only via ylt easylog) does not
# compile with clang-21's consteval checking (FMT_STRING errors).
# extra_flags.cmake: -Wno-error=thread-safety (see there).
if [ ! -f $BD/build.ninja ]; then
  cmake -S $SRC -B $BD -G Ninja \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
    -DBUILD_UNIT_TESTS=ON -DBUILD_EXAMPLES=OFF -DBUILD_BENCHMARK=OFF \
    -DWITH_STORE_RUST=OFF -DUSE_CUDA=OFF -DUSE_ETCD=OFF -DUSE_REDIS=OFF \
    -DUSE_HTTP=ON -DUSE_TCP=ON -DCMAKE_CXX_FLAGS="-DFMT_CONSTEVAL=" -DCMAKE_PROJECT_INCLUDE=$B/scripts/mooncake/extra_flags.cmake $MOONCAKE_EXTRA_CMAKE
fi
ninja -C $BD -j$JOBS "${TARGETS[@]}"
