#!/bin/bash
# rtlaunch.sh with the fixed CDSPass (wt-halide-llvm, branch triage-halide).
P=/home/bdemsky/mc/benchmarks/wt-halide-llvm/build/libCDSPass.so
case " $* " in
  *" -ffreestanding "*"x86_64-unknown-unknown-unknown"*" -emit-llvm "*)
    exec clang-21 -Xclang -load -Xclang "$P" -fpass-plugin="$P" "${@:2}" ;;
esac
exec "$@"
