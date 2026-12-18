set -eu
mkdir -p halide-native
S=$B/src/halide
G=$S/build-native/test/generator
for n in 40 100 200 400 2000 small;do
 name=lost_wakeup$n
 src=$B/scripts/halide/triage/thread_pool_lost_wakeup_${n}_aottest.cpp
 target=thread_pool_lost_wakeup
 if [[ "$n" = small ]];then name=keep_awake_small; src=$B/scripts/halide/keep_awake_small_aottest.cpp; target=thread_pool_keep_awake;fi
 clang++-21 --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -std=c++17 -O0 -g -I$S/test/common -I$S/tools -I$G -I$S/src/runtime "$src" -o halide-native/$name "$G/lib$target.a" "$G/lib$target.runtime.a" -ldl -lpthread
done
