#!/bin/bash
# Inside bin/dk.  T6 reproducer (rwlock_np.cc), native then C11Tester (lib-next), 4 GB / 20 s caps.
cd "$(dirname "$0")"
export C11TESTER_DIR=/home/bdemsky/mc/benchmarks/lib-next CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so
clang++-21 rwlock_np.cc -o rwlock_np_native && ./rwlock_np_native
/home/bdemsky/mc/benchmarks/bin/c++ rwlock_np.cc -o rwlock_np
( LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x1" timeout 10 ./rwlock_np 2>&1 | grep -aE "^ok|buggy|complete,|killed|alloc|rror|Deadlock" | head ; echo "exit ${PIPESTATUS[0]}" )
echo "with scripts/mooncake/rwlock_np_shim.so:"
( LD_PRELOAD=$PWD/../rwlock_np_shim.so LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x3" timeout 10 ./rwlock_np 2>&1 | grep -aE "^ok|buggy|complete," ; echo "exit ${PIPESTATUS[0]}" )
