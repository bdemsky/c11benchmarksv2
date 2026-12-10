#!/bin/bash
# Build PCSX2's dependencies missing from the c11bench image (native clang,
# not instrumented) into deps/pcsx2/prefix.  Run under bin/dk.
set -ex
D=/home/bdemsky/mc/benchmarks/deps/pcsx2
P=$D/prefix
GID=--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15
export CC=clang-21 CXX=clang++-21 CFLAGS="$GID" CXXFLAGS="$GID" LDFLAGS="$GID"
cd $D/dl
[ -f plutovg.tgz ] || curl -sL -o plutovg.tgz https://github.com/sammycage/plutovg/archive/v1.3.2/plutovg-1.3.2.tar.gz
[ -f plutosvg.tgz ] || curl -sL -o plutosvg.tgz https://github.com/sammycage/plutosvg/archive/v0.0.7/plutosvg-0.0.7.tar.gz
[ -f ryml.tgz ] || curl -sL -o ryml.tgz https://github.com/biojppm/rapidyaml/releases/download/v0.12.1/rapidyaml-0.12.1-src.tgz
[ -f ffmpeg.tar.xz ] || curl -sL -o ffmpeg.tar.xz https://ffmpeg.org/releases/ffmpeg-7.1.1.tar.xz
[ -f libpcap.tgz ] || curl -sL -o libpcap.tgz https://www.tcpdump.org/release/libpcap-1.10.5.tar.gz
mkdir -p $D/b && cd $D/b
C="-DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=$P -DCMAKE_INSTALL_PREFIX=$P -DBUILD_SHARED_LIBS=ON -G Ninja"
tar xf ../dl/plutovg.tgz && cmake -S plutovg-1.3.2 -B plutovg-b $C -DPLUTOVG_BUILD_EXAMPLES=OFF && ninja -j8 -C plutovg-b install
tar xf ../dl/plutosvg.tgz && cmake -S plutosvg-0.0.7 -B plutosvg-b $C -DPLUTOSVG_ENABLE_FREETYPE=ON -DPLUTOSVG_BUILD_EXAMPLES=OFF && ninja -j8 -C plutosvg-b install
tar xf ../dl/ryml.tgz && cmake -S rapidyaml-0.12.1-src -B ryml-b $C -DRYML_WITH_TAB_TOKENS=ON && ninja -j8 -C ryml-b install
tar xf ../dl/libpcap.tgz && (cd libpcap-1.10.5 && ./configure --prefix=$P --disable-dbus --disable-rdma --disable-bluetooth --disable-usb && make -j8 && make install)
tar xf ../dl/ffmpeg.tar.xz && (cd ffmpeg-7.1.1 && ./configure --prefix=$P --cc=clang-21 --cxx=clang++-21 --enable-shared --disable-static --disable-programs --disable-doc --disable-everything --disable-x86asm && make -j8 && make install)
