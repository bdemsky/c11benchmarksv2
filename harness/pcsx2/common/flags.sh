# Shared compile settings for the PCSX2 harnesses (sourced by */build.sh).
S=/home/bdemsky/mc/benchmarks/src/pcsx2
P=/home/bdemsky/mc/benchmarks/deps/pcsx2/prefix
CXX=${CXX:-clang++-21}
CXXFLAGS=${CXXFLAGS:-}
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
PCSX2_DEFS="-DFMT_USE_EXCEPTIONS=0 -DFMT_USE_RTTI=0 -D_M_X86=1 -D__POSIX__ -DX11_API -DXBYAK_NO_EXCEPTION -DST_NO_EXCEPTION_HANDLING"
PCSX2_INC="-I$S/3rdparty/xbyak -I$S/pcsx2 -I$S/build-native/pcsx2 -I$S/build-native/common/include -I$S/3rdparty/include -I$S -I$S/3rdparty/fast_float/include -I$S/3rdparty/imgui/include -I$S/3rdparty/fmt/include -I$S/3rdparty/simpleini/include -I$S/3rdparty/rapidjson/include -I$S/3rdparty/lzma/include -I$S/3rdparty/libchdr/include -I$S/3rdparty/rcheevos/include -I$S/3rdparty/ccc/src -I$S/3rdparty/cpuinfo/include -I$S/3rdparty/zydis/include -I$S/3rdparty/zydis/dependencies/zycore/include -isystem $P/include"
BASEFLAGS="$GID -std=gnu++20 -O1 -g -pthread -fno-exceptions -fno-strict-aliasing -march=x86-64-v2 -w -include $S/pcsx2/PrecompiledHeader.h"
