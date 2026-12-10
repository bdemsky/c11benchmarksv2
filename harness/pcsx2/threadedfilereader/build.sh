#!/bin/bash
# Build the ThreadedFileReader harness. CXX (default clang++-21) and CXXFLAGS may be overridden.
set -e
H=$(cd "$(dirname "$0")" && pwd)
source "$H/../common/flags.sh"
O=${OUT:-$H/build}
mkdir -p "$O"
C="$CXX $BASEFLAGS $PCSX2_DEFS $PCSX2_INC $CXXFLAGS"
$C -c "$S/pcsx2/CDVD/ThreadedFileReader.cpp" -o "$O/ThreadedFileReader.o"
$C -c "$S/pcsx2/CDVD/FlatFileReader.cpp"     -o "$O/FlatFileReader.o"
$C -c "$S/common/Linux/LnxThreads.cpp"       -o "$O/LnxThreads.o"
$C -c "$S/common/SmallString.cpp"            -o "$O/SmallString.o"
$C -c "$S/common/Semaphore.cpp"              -o "$O/Semaphore.o"
$C -c "$S/3rdparty/fmt/src/format.cc"        -o "$O/fmt_format.o"
$C -c "$H/../common/stubs_common.cpp"        -o "$O/stubs_common.o"
$C -c "$H/stubs.cpp"                         -o "$O/stubs.o"
$C -c "$H/harness.cpp"                       -o "$O/harness.o"
$CXX $GID -pthread $CXXFLAGS "$O"/{harness,stubs,stubs_common,ThreadedFileReader,FlatFileReader,LnxThreads,Semaphore,SmallString,fmt_format}.o -o "$O/harness"
echo "built $O/harness"
