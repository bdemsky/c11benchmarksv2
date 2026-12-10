#!/bin/bash
# CMAKE_C_COMPILER_LAUNCHER for the build-c11 Halide tree.  Halide compiles its
# runtime (src/runtime/*.cpp) to LLVM IR with "$launcher clang ... -emit-llvm";
# for the 64-bit x86 runtime modules only, inject the CDSPass plugin so the
# runtime's atomics/accesses become C11Tester calls.  Everything else runs as is.
P=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so
case " $* " in
  *" -ffreestanding "*"x86_64-unknown-unknown-unknown"*" -emit-llvm "*)
    # the plugin is built for LLVM 21, so use clang-21 for these modules
    exec clang-21 -Xclang -load -Xclang "$P" -fpass-plugin="$P" "${@:2}" ;;
esac
exec "$@"
