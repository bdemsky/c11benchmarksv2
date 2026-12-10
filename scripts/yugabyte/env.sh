# Common env for YB builds (sourced inside the container).
export YB_PYTHON_VERSION=3.14
export YB_THIRDPARTY_DIR=/opt/yb-build/thirdparty/yugabyte-db-thirdparty-v20261204151426-7890b3fbb2-ubuntu2404-x86_64-clang21
export YB_LLVM_TOOLCHAIN_DIR=/usr/lib/llvm-21
export YB_SUPPRESS_LLVM_TOOLCHAIN_MISMATCH_WARNING=1
export C11TESTER_DIR=${C11TESTER_DIR:-/home/bdemsky/mc/benchmarks/lib-next}
export CDSPASS_PLUGIN=${CDSPASS_PLUGIN:-/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so}
export CMAKE_POLICY_VERSION_MINIMUM=3.5
