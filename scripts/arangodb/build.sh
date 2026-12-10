#!/bin/bash
# Usage: bin/dk scripts/arangodb/build.sh c11|native [ninja targets...]
# Rerunnable: configures once per build dir, then builds only the given targets.
set -e
B=/home/bdemsky/mc/benchmarks
S=$B/src/arangodb
kind=$1; shift
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
if [ "$kind" = c11 ]; then
  CCX="-DCMAKE_C_COMPILER=$B/scripts/arangodb/cc-sel -DCMAKE_CXX_COMPILER=$B/scripts/arangodb/c++-sel"
else
  CCX="-DCMAKE_C_COMPILER=clang-21 -DCMAKE_CXX_COMPILER=clang++-21"
fi
# container: gcc-16 without libstdc++-16-dev -> pin clang to gcc 15
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
# omp.h: no libomp-dev in the image; faiss (linked into arangodbtests, not exercised) gets libgomp's header
OMPI="-isystem $B/scripts/arangodb/ompinc"
# lld: ArangoDB's static libs have circular deps that ld.bfd's ordering rejects
export CFLAGS="$GID $OMPI" CXXFLAGS="$GID $OMPI" LDFLAGS="$GID -fuse-ld=lld"
# trees configured before OMPI was added (build-native) get omp.h via CPATH (no rebuild)
export CPATH=$B/scripts/arangodb/ompinc
GOMP=/usr/lib/gcc/x86_64-linux-gnu/15/libgomp.so
mkdir -p $S/build-$kind; cd $S/build-$kind
[ -f build.ninja ] || cmake -G Ninja $CCX -DCMAKE_BUILD_TYPE=Debug \
  -DUSE_MAINTAINER_MODE=ON -DUSE_GOOGLE_TESTS=ON -DUSE_FAIL_ON_WARNINGS=OFF \
  -DUSE_JEMALLOC=OFF -DUSE_JEMALLOC_PROF=OFF -DUSE_JEMALLOC_CHECKS=OFF \
  -DUSE_LIBUNWIND=OFF -DUSE_MINIMAL_DEBUGINFO=ON \
  -DOpenMP_C_FLAGS=-fopenmp=libgomp -DOpenMP_C_LIB_NAMES=gomp \
  -DOpenMP_CXX_FLAGS=-fopenmp=libgomp -DOpenMP_CXX_LIB_NAMES=gomp -DOpenMP_gomp_LIBRARY=$GOMP \
  -DBLAS_LIBRARIES=/home/bdemsky/mc/benchmarks/scripts/arangodb/blasstub/libblasstub.a -DLAPACK_LIBRARIES=/home/bdemsky/mc/benchmarks/scripts/arangodb/blasstub/libblasstub.a \
  -DBUILD_SCHEDULER_PERF_TEST=ON -DMAKE_JOBS=-j4 ${EXTRA_CMAKE} ..
ninja -j${JOBS:-6} "$@"
