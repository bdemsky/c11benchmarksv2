#!/bin/bash
# Build weakexp.cc against YB's thirdparty libc++ (instrumented) and natively. Run inside scripts/yugabyte/dk-yb.
cd /home/bdemsky/mc/benchmarks/scripts/yugabyte/repro
F="-nostdinc++ -isystem /opt/yb-build/thirdparty/yugabyte-db-thirdparty-v20261204151426-7890b3fbb2-ubuntu2404-x86_64-clang21/installed/uninstrumented/libcxx/include/c++/v1 -stdlib=libc++ -g -O1 weakexp.cc -L/opt/yb-build/thirdparty/yugabyte-db-thirdparty-v20261204151426-7890b3fbb2-ubuntu2404-x86_64-clang21/installed/uninstrumented/libcxx/lib -Wl,-rpath,/opt/yb-build/thirdparty/yugabyte-db-thirdparty-v20261204151426-7890b3fbb2-ubuntu2404-x86_64-clang21/installed/uninstrumented/libcxx/lib -lc++ -lc++abi"
env C11TESTER_DIR=/home/bdemsky/mc/benchmarks/lib-next CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so /home/bdemsky/mc/benchmarks/bin/c++ $F -o weakexp
clang++-21 $F -o weakexp-native
