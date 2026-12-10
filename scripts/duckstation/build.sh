#!/bin/bash
# Usage: dk scripts/duckstation/build.sh c11|native [targets...]
# Env: JOBS (default 6). c11 uses lib-next unless C11TESTER_DIR/CDSPASS_PLUGIN are set.
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/duckstation
kind=$1; shift
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
# c11rel: instrumented Release build (DebugAssert off), to step around tool problem T1 (gettid)
BT=Debug; [ "$kind" = c11rel ] && BT=Release
if [ "$kind" = c11 ] || [ "$kind" = c11rel ]; then
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21"
fi
# libxcb-xkb-dev is not in the image: header from the Ubuntu .deb (deps/duckstation/xcbxkb)
X=$B/deps/duckstation/xcbxkb
export CFLAGS="-isystem $X/inc" CXXFLAGS="-isystem $X/inc" LDFLAGS="-L$X/lib -Wl,--as-needed"
mkdir -p $S/build-$kind; cd $S/build-$kind
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=$BT \
  -DCMAKE_C_FLAGS_DEBUG="-g -O1" -DCMAKE_CXX_FLAGS_DEBUG="-g -O1" -DCMAKE_C_FLAGS_RELEASE="-g -O1 -DNDEBUG" -DCMAKE_CXX_FLAGS_RELEASE="-g -O1 -DNDEBUG" \
  -DBUILD_TESTS=ON -DENABLE_VULKAN=OFF -DENABLE_OPENGL=OFF -DECM_DIR=$B/deps/duckstation/ecm/share/ECM/cmake $DS_CMAKE_EXTRA $S
ninja -j${JOBS:-6} "$@"
