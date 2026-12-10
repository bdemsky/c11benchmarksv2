#!/bin/bash
# Build QGroundControl (src/qgc @ b906647) with its unit tests against the
# Qt 6.12.0 built by qt-build.sh.
#   bin/dk scripts/qgc/build.sh native   -> src/qgc/build-native  (clang-21, deps/qt612/native)
#   bin/dk scripts/qgc/build.sh c11      -> src/qgc/build-c11     (bin/cc, bin/c++, deps/qt612/c11,
#                                                                   host tools from deps/qt612/native)
# Qt is 6.12.0, exactly what build-config.json pins (6.12.1 made the private
# QHwVideoBuffer::format() final, which QGC's GstHwVideoBuffer overrides).
# QGC_GST_ENABLE_GPU_PATHS=OFF: the GLMemory path compiles a GLX bridge whenever
# the GStreamer x11 headers exist, which needs Qt's xcb support; the image lacks
# the libxcb-*-dev packages, so Qt has no xcb.  This also leaves out
# QGCRhiCapture.cc, whose only test needs OpenGL on an X display anyway.
# CMAKE_BUILD_TYPE=Debug: QGC compiles MockLink (needed by the test harness) only in
# Debug builds; -O1 instead of -O0 to keep the instrumented runs affordable.
set -e
VARIANT=$1; shift || true
BENCH=/home/bdemsky/mc/benchmarks
Q=$BENCH/deps/qt612
S=$BENCH/src/qgc
B=$S/build-$VARIANT
J=${J:-8}
case $VARIANT in
native) CC=clang-21; CXX=clang++-21; EXTRA=() ;;
c11) CC=$BENCH/bin/cc; CXX=$BENCH/bin/c++
     EXTRA=(-DQT_HOST_PATH=$Q/native -DQT_HOST_PATH_CMAKE_DIR=$Q/native/lib/cmake) ;;
*) echo "usage: $0 native|c11"; exit 1 ;;
esac
if [ ! -f $B/build.ninja ]; then
	cmake -G Ninja -S $S -B $B \
		-DCMAKE_BUILD_TYPE=Debug -DCMAKE_C_FLAGS_DEBUG="-g -O1" -DCMAKE_CXX_FLAGS_DEBUG="-g -O1" \
		-DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
		-DCMAKE_PREFIX_PATH=$Q/$VARIANT \
		-DQGC_GST_ENABLE_GPU_PATHS=OFF \
		-DQGC_BUILD_TESTING=ON -DQGC_ENABLE_WERROR=OFF \
		-DQGC_ENABLE_FFMPEG_VIDEO=OFF -DQGC_BUILD_INSTALLER=OFF \
		-DQGC_LINK_PARALLEL_LEVEL=2 \
		-DCPM_SOURCE_CACHE=$BENCH/deps/qgc-cpm \
		-DPython3_EXECUTABLE=$BENCH/deps/qgc-pylib/python3 -DQGC_AUTO_PYTHON_VENV=OFF \
		"${EXTRA[@]}" "$@"
fi
[ -n "$CONFIGURE_ONLY" ] && exit 0
cmake --build $B -j$J
