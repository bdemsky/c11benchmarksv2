#!/bin/bash
# Build the font.cpp harness. Usage: CXX=... CXXFLAGS=... ./build.sh  -> ./harness
# Compiles the program's own font.cpp, font_internal.cpp, fontft.cpp and fontft_internal.cpp
# with the harness and stubs, and links the program's vendored FreeType and zlib.
#
# FreeType and zlib are third-party libraries, taken prebuilt from the native build tree
# (build-native) by default. Set FREETYPE_LIB / ZLIB_LIB to use other builds (for example
# instrumented ones); the font library code under test is always compiled by this script.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
S="${SHADPS4_SRC:-/home/bdemsky/mc/benchmarks/src/shadps4}"
B="${SHADPS4_BUILD:-$S/build-native}"
CXX="${CXX:-clang++-21}"
GCC_DIR="${GCC_INSTALL_DIR:---gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15}"
FREETYPE_LIB="${FREETYPE_LIB:-$B/externals/freetype/libfreetype.a}"
ZLIB_LIB="${ZLIB_LIB:-$B/_deps/zlib-build/libz.a}"
INC="-I$S/src -I$S -I$HERE -isystem $S/externals/fmt/include -isystem $S/externals/magic_enum/include \
 -isystem $S/externals/boost-pfr/include -isystem $S/externals/ext-boost \
 -isystem $S/externals/robin-map/include -isystem $S/externals/xbyak -isystem $S/externals/toml11/include \
 -isystem $S/externals/json/include -isystem $B/externals/freetype/include -isystem $S/externals/freetype/include \
 -isystem $S/externals/imgui"
BASE="$GCC_DIR -std=gnu++23 -O1 -g -fPIE -march=x86-64-v3 -Wno-invalid-offsetof -DFMT_HEADER_ONLY \
 -DIMGUI_USER_CONFIG=\"imgui/imgui_config.h\" --embed-dir=$S/src/imgui/renderer/fonts -Wno-c23-extensions"
SRCS="$HERE/harness.cpp $HERE/stubs.cpp $HERE/../common/stub_common.cpp \
 $S/src/core/libraries/font/font.cpp \
 $S/src/core/libraries/font/font_internal.cpp \
 $S/src/core/libraries/font/fontft.cpp \
 $S/src/core/libraries/font/fontft_internal.cpp"
OBJDIR="$HERE/obj"; mkdir -p "$OBJDIR"
OBJS=""
for f in $SRCS; do
  o="$OBJDIR/$(basename "${f%.cpp}").o"
  $CXX $BASE $INC $CXXFLAGS -c "$f" -o "$o"
  OBJS="$OBJS $o"
done
$CXX $GCC_DIR $CXXFLAGS $OBJS "$FREETYPE_LIB" "$ZLIB_LIB" -o "$HERE/harness" -pthread $LDFLAGS
echo "built $HERE/harness"
