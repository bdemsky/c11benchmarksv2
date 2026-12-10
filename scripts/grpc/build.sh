#!/bin/bash
# Build gRPC test binaries (run inside bin/dk).
#   build.sh native|c11 TARGET...
# Rerunnable: configures once, then rebuilds only what changed.  For c11 the
# instrumented tree uses the lib-next runtime/plugin (override with env).
set -e
MODE=$1; shift
TARGETS=("$@")
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(party_mpsc_test memory_quota_stress_test)
B=/home/bdemsky/mc/benchmarks
SRC=$B/src/grpc
JOBS=${JOBS:-6}
export C11TESTER_DIR=${C11TESTER_DIR:-$B/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-$B/lib-next/libCDSPass.so}
case $MODE in
  native) CC=clang-21; CXX=clang++-21; BD=$SRC/build-native ;;
  c11) CC=$B/bin/cc; CXX=$B/bin/c++; BD=$SRC/build-c11 ;;
  *) echo "mode native|c11"; exit 1 ;;
esac
if [ ! -f $BD/build.ninja ]; then
  # OPENSSL_NO_ASM: BoringSSL assembly cannot be instrumented.
  cmake -S $SRC -B $BD -G Ninja \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX \
    -DCMAKE_C_FLAGS="-DOPENSSL_NO_ASM" -DCMAKE_CXX_FLAGS="-DOPENSSL_NO_ASM" \
    -DgRPC_BUILD_TESTS=ON -DgRPC_DOWNLOAD_ARCHIVES=OFF \
    -DgRPC_BUILD_GRPC_CSHARP_PLUGIN=OFF -DgRPC_BUILD_GRPC_NODE_PLUGIN=OFF \
    -DgRPC_BUILD_GRPC_OBJECTIVE_C_PLUGIN=OFF -DgRPC_BUILD_GRPC_PHP_PLUGIN=OFF \
    -DgRPC_BUILD_GRPC_PYTHON_PLUGIN=OFF -DgRPC_BUILD_GRPC_RUBY_PLUGIN=OFF \
    -DOPENSSL_NO_ASM=ON
fi
ninja -C $BD -j$JOBS "${TARGETS[@]}"
