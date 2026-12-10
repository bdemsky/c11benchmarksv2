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
