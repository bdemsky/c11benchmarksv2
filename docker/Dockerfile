# libstdc++-16-dev: gcc-16 is the default GCC, and clang picks its (otherwise
#   header-less) installation.  llvm/clang-22: Halide needs LLVM >= 22.
# Build/run environment for the C11Tester paper benchmarks.  Same release as
# the host (Ubuntu 26.04, glibc), so the host-built libmodel.so and
# libCDSPass.so work unchanged; /home/bdemsky/mc is mounted at the same path.
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential clang-21 llvm-21-dev libclang-21-dev lld-21 libc++-21-dev \
    cmake ninja-build meson pkg-config git curl ca-certificates python3 python3-pip \
    autoconf automake libtool flex bison nasm gperf unzip xz-utils rsync gdb file \
    zlib1g-dev libbz2-dev liblz4-dev libzstd-dev libsnappy-dev liblzma-dev libxxhash-dev \
    libssl-dev libcurl4-openssl-dev libzip-dev libgflags-dev libgoogle-glog-dev \
    libprotobuf-dev protobuf-compiler libleveldb-dev libgtest-dev libgmock-dev \
    libboost-all-dev libfmt-dev libspdlog-dev libjsoncpp-dev libyaml-cpp-dev \
    libevent-dev libunwind-dev libnuma-dev libibverbs-dev librdmacm-dev libelf-dev \
    libtbb-dev libgmp-dev libicu-dev libreadline-dev libncurses-dev libedit-dev \
    libcapstone-dev libfreetype-dev libpng-dev libjpeg-dev libwebp-dev \
    libsdl2-dev libsdl3-dev libglfw3-dev libdbus-1-dev libwayland-dev libxkbcommon-dev \
    libx11-dev libxrandr-dev libxi-dev libxcursor-dev libxinerama-dev libxss-dev \
    libpulse-dev libasound2-dev libvulkan-dev glslang-tools libegl-dev libgl-dev \
    qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-multimedia-dev \
    qt6-positioning-dev qt6-svg-dev qt6-charts-dev qt6-tools-dev qt6-connectivity-dev \
    qt6-serialport-dev qt6-location-dev qt6-shadertools-dev qt6-websockets-dev \
    libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
    libstdc++-16-dev libfuse3-dev libgoogle-perftools-dev libprotoc-dev weston \
    llvm-22-dev libclang-22-dev clang-22 lld-22 \
    && rm -rf /var/lib/apt/lists/*
RUN groupadd -g 1000 bench 2>/dev/null || true; \
    useradd -m -u 1000 -g 1000 -d /home/bdemsky bdemsky 2>/dev/null || true
