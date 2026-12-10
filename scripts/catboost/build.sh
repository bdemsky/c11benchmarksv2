#!/bin/bash
# Usage: bin/dk scripts/catboost/build.sh c11|native [ninja targets...]
# Rerunnable: configures once per build dir, then ninja.  JOBS (default 6).
# The c11 build uses lib-next unless C11TESTER_DIR/CDSPASS_PLUGIN are set.
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/catboost
kind=$1; shift
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
if [ "$kind" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$B/bin/cc -DCMAKE_CXX_COMPILER=$B/bin/c++ -DCMAKE_ASM_COMPILER=clang-21"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21 -DCMAKE_ASM_COMPILER=clang-21"
fi
# container has gcc-16 without libstdc++-16-dev; catboost uses its own libc++
# (contrib/libs/cxxsupp) but still needs crt*/libgcc from a gcc install dir
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
# numpy/cython (configure of python modules needs them): pip --target deps/pylib-catboost
export PYTHONPATH=$B/deps/pylib-catboost
export PATH=$PATH:$B/deps/pylib-catboost/bin
# Only util/, library/, contrib/ are needed: drop catboost/ (its jvm/spark
# packages need Java + SWIG at configure time).  Idempotent source edit:
sed -i 's/^add_subdirectory(catboost)$/# add_subdirectory(catboost)  # c11tester bring-up: not needed/' $S/CMakeLists.linux-x86_64.txt
# Extra test targets (scripts/catboost/c11-targets.cmake), idempotent:
grep -q c11-targets.cmake $S/CMakeLists.linux-x86_64.txt || echo 'include(/home/bdemsky/mc/benchmarks/scripts/catboost/c11-targets.cmake)  # c11tester bring-up' >> $S/CMakeLists.linux-x86_64.txt
mkdir -p $S/build-$kind; cd $S/build-$kind
# ragel 6.10 is normally provided by conan; built by hand into deps/ragel
mkdir -p bin; cp -f $B/deps/ragel/bin/ragel bin/ragel
# Overrides vs. the official build_native.py:
#  * no toolchain file (build/toolchains/clang.toolchain wants plain clang/clang++
#    and -fuse-ld=lld); compilers given directly, GNU ld
#  * no conan (only ragel needed for the targets below)
#  * -lc -lm as standard libraries (as in clang.toolchain; catboost links -nodefaultlibs)
#  * CUSTOM_ALLOCATORS=OFF: system malloc instead of tcmalloc/lfalloc
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_FLAGS="$GID" -DCMAKE_CXX_FLAGS="$GID" -DCMAKE_ASM_FLAGS="$GID" \
  -DCMAKE_EXE_LINKER_FLAGS="$GID" -DCMAKE_SHARED_LINKER_FLAGS="$GID" \
  -DCMAKE_C_STANDARD_LIBRARIES="-lc -lm" -DCMAKE_CXX_STANDARD_LIBRARIES="-lc -lm" \
  -DCUSTOM_ALLOCATORS=OFF -DCATBOOST_MAX_LINK_JOBS=2 \
  -DCMAKE_PROJECT_INCLUDE=$B/scripts/catboost/project-include.cmake \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON $S
ninja -j${JOBS:-6} "$@"
