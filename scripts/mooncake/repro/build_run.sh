#!/bin/bash
# Inside bin/dk: builds the reproducers and runs them under lib-next, 10 s timeout, 4 GB cap via ulimit.
cd "$(dirname "$0")"
export C11TESTER_DIR=/home/bdemsky/mc/benchmarks/lib-next CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so
clang-21 -shared -fPIC -O1 rwlock_ctor_lib.c -o librwlock_ctor_lib.so
clang-21 -shared -fPIC -O1 rwlock_ctor_lib.c -L$C11TESTER_DIR -lmodel -o librwlock_ctor_lib2.so
/home/bdemsky/mc/benchmarks/bin/c++ -g rwlock_ctor.cc -L. -lrwlock_ctor_lib2 -Wl,-rpath,$PWD -o rwlock_ctor2
( ulimit -v 4000000; LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x3" timeout 10 ./rwlock_ctor2 2>&1 | grep -E "lib_value|buggy|complete,|killed|alloc" ; echo "ctor2 exit ${PIPESTATUS[0]}" )
/home/bdemsky/mc/benchmarks/bin/c++ -g rwlock_ctor.cc -L. -lrwlock_ctor_lib -Wl,-rpath,$PWD -o rwlock_ctor
clang++-21 -g rwlock_ctor.cc -L. -lrwlock_ctor_lib -Wl,-rpath,$PWD -o rwlock_ctor_native && ./rwlock_ctor_native
( ulimit -v 4000000; LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x3" timeout 10 ./rwlock_ctor 2>&1 | grep -E "lib_value|buggy|complete,|killed|alloc" ; echo "exit ${PIPESTATUS[0]}" )
/home/bdemsky/mc/benchmarks/bin/c++ -g rwlock_dlopen.cc -ldl -o rwlock_dlopen
( ulimit -v 4000000; LD_LIBRARY_PATH=$C11TESTER_DIR C11TESTER="-v1 -x3" timeout 10 ./rwlock_dlopen 2>&1 | grep -E "dlopen|buggy|complete,|killed|alloc" ; echo "exit ${PIPESTATUS[0]}" )
