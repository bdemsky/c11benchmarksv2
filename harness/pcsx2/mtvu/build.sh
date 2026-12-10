#!/bin/bash
# Build the MTVU harness. CXX (default clang++-21) and CXXFLAGS may be overridden.
set -e
H=$(cd "$(dirname "$0")" && pwd)
source "$H/../common/flags.sh"
O=${OUT:-$H/build}
mkdir -p "$O"
C="$CXX $BASEFLAGS $PCSX2_DEFS $PCSX2_INC $CXXFLAGS"
$C -c "$S/pcsx2/MTVU.cpp"               -o "$O/MTVU.o"
$C -c "$S/common/Semaphore.cpp"         -o "$O/Semaphore.o"
$C -c "$S/common/Linux/LnxThreads.cpp"  -o "$O/LnxThreads.o"
$C -c "$S/common/AlignedMalloc.cpp"     -o "$O/AlignedMalloc.o"
$C -c "$H/../common/stubs_common.cpp"   -o "$O/stubs_common.o"
$C -c "$H/../common/stubs_config.cpp"   -o "$O/stubs_config.o"
$C -c "$H/stubs.cpp"                    -o "$O/stubs.o"
$C -c "$H/harness.cpp"                  -o "$O/harness.o"
$CXX $GID -pthread $CXXFLAGS "$O"/{harness,stubs,stubs_common,stubs_config,MTVU,Semaphore,LnxThreads,AlignedMalloc}.o -o "$O/harness"
echo "built $O/harness"
