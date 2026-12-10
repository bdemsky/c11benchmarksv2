#!/bin/bash
# Usage: dk scripts/v8/mktc.sh  -- creates clang_base_path dirs tc-native and tc-c11.
# The image's clang-21 has no compiler-rt; libclang_rt.builtins comes from the
# Ubuntu libclang-rt-21-dev .deb extracted in deps/v8/clangrt.
set -e
B=/home/bdemsky/mc/benchmarks
T=$B/scripts/v8
RT=$B/deps/v8/clangrt/root/usr/lib/llvm-21/lib/clang/21/lib/linux
for k in native c11; do
  d=$T/tc-$k
  rm -rf $d; mkdir -p $d/bin $d/lib/clang/21/lib/x86_64-unknown-linux-gnu
  for f in /usr/lib/llvm-21/bin/*; do
    case $(basename $f) in clang|clang++|clang-21|clang-cpp) ;; *) ln -s $f $d/bin/ ;; esac
  done
  ln -s /usr/lib/llvm-21/lib/clang/21/include $d/lib/clang/21/include
  for f in $RT/*x86_64*; do
    n=$(basename $f); n=${n/-x86_64/}
    ln -s $f $d/lib/clang/21/lib/x86_64-unknown-linux-gnu/$n
  done
done
cat > $T/filter.inc <<'X'
# clang-21 does not know some flags Chromium's build passes for its trunk clang: drop them.
args=()
for a in "$@"; do
  case "$a" in
    -fdiagnostics-show-inlining-chain|-fno-lifetime-dse|-fno-module-local-hints|-fsanitize-ignore-for-ubsan-feature=*) ;;
    # without -fsanitize-ignore-for-ubsan-feature, Chromium's UBSan trap hardening would turn on
    # __has_feature(undefined_behavior_sanitizer) (sandbox/testing.cc then needs the UBSan runtime)
    -fsanitize=array-bounds|-fsanitize-trap=array-bounds|-fsanitize=return|-fsanitize-trap=return|-fsanitize=unreachable|-fsanitize-trap=unreachable) ;;
    *) args+=("$a") ;;
  esac
done
# sanitizer/*.h (src/sandbox/testing.cc) are in libclang-rt-21-dev, not in the image
case " ${args[*]} " in *" -c "*) args+=(-isystem /home/bdemsky/mc/benchmarks/deps/v8/clangrt/root/usr/lib/llvm-21/lib/clang/21/include) ;; esac
set -- "${args[@]}"
X
cat > $T/tc-native/bin/clang <<'X'
#!/bin/bash
. /home/bdemsky/mc/benchmarks/scripts/v8/filter.inc
exec /usr/lib/llvm-21/bin/clang "$@"
X
cat > $T/tc-native/bin/clang++ <<'X'
#!/bin/bash
. /home/bdemsky/mc/benchmarks/scripts/v8/filter.inc
exec /usr/lib/llvm-21/bin/clang++ "$@"
X
for n in clang clang++; do
cat > $T/tc-c11/bin/$n <<X
#!/bin/bash
# Instrumented compile/link via bin/$( [ $n = clang ] && echo cc || echo c++ ).  Build-time tools of V8
# (run during the build) are not linked instrumented: the native build's binary is copied.
B=/home/bdemsky/mc/benchmarks
. \$B/scripts/v8/filter.inc
out=""; prev=""
for a in "\$@"; do [ "\$prev" = "-o" ] && out="\$a"; prev="\$a"; done
# Rust build scripts (toolchain clang_x64_for_rust_host_build_tools) run during the build: native.
case "\$out" in *clang_x64_for_rust_host_build_tools/*) exec /usr/lib/llvm-21/bin/$n "\$@" ;; esac
# bin/c++ runs /usr/bin/clang++-21; with -no-canonical-prefixes it cannot find ld.lld by itself
args=(); for a in "\$@"; do [ "\$a" = -fuse-ld=lld ] && a=--ld-path=/usr/lib/llvm-21/bin/ld.lld; args+=("\$a"); done
set -- "\${args[@]}"
case "\$(basename "\$out")" in
  mksnapshot|torque|bytecode_builtins_list_generator|gen-regexp-special-case)
    exec cp "\$B/src/v8/v8/out/native/\$(basename "\$out")" "\$out" ;;
esac
export C11TESTER_DIR=\${C11TESTER_DIR:-\$B/lib-next}
export CDSPASS_PLUGIN=\${CDSPASS_PLUGIN:-\$B/lib-next/libCDSPass.so}
exec \$B/bin/$( [ $n = clang ] && echo cc || echo c++ ) "\$@"
X
done
chmod +x $T/tc-*/bin/clang $T/tc-*/bin/clang++
