#!/bin/bash
# Build the audioout.cpp harness. Usage: CXX=... CXXFLAGS=... ./build.sh  -> ./harness
# Compiles the program's own audioout.cpp and audioout_mastering.cpp with the harness and stubs.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
S="${SHADPS4_SRC:-/home/bdemsky/mc/benchmarks/src/shadps4}"
CXX="${CXX:-clang++-21}"
GCC_DIR="${GCC_INSTALL_DIR:---gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15}"
INC="-I$S/src -I$S -I$HERE -isystem $S/externals/fmt/include -isystem $S/externals/magic_enum/include \
 -isystem $S/externals/boost-pfr/include -isystem $S/externals/ext-boost \
 -isystem $S/externals/robin-map/include -isystem $S/externals/xbyak -isystem $S/externals/toml11/include -isystem $S/externals/json/include"
BASE="$GCC_DIR -std=gnu++23 -O1 -g -fPIE -march=x86-64-v3 -Wno-invalid-offsetof -DFMT_HEADER_ONLY"
SRCS="$HERE/harness.cpp $HERE/stubs.cpp $HERE/../common/stub_common.cpp \
 $S/src/core/libraries/audio/audioout.cpp \
 $S/src/core/libraries/audio/audioout_mastering.cpp"
OBJDIR="$HERE/obj"; mkdir -p "$OBJDIR"
OBJS=""
for f in $SRCS; do
  o="$OBJDIR/$(basename "${f%.cpp}").o"
  $CXX $BASE $INC $CXXFLAGS -c "$f" -o "$o"
  OBJS="$OBJS $o"
done
$CXX $GCC_DIR $CXXFLAGS $OBJS -o "$HERE/harness" -pthread $LDFLAGS
echo "built $HERE/harness"
