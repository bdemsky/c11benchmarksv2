set -eu
H=$B/src/hhvm
D=/work/hhvm
G=$B/src/mooncake/build-native
mkdir -p "$D/hphp/util" "$D/folly/portability"
cd "$D"
mkdir -p annotations; cp "$B/wt-codexfix/include/c11t-guided.h" annotations/; if test -f hphp/util/concurrent-slist.h; then mv hphp/util/concurrent-slist.h previous.h; fi
# Resolve the two Folly wrappers with their x86-64 / GTest equivalents.
echo '#include <gtest/gtest.h>' >folly/portability/GTest.h
echo 'namespace folly { inline void asm_volatile_pause() { __builtin_ia32_pause(); } }' >folly/portability/Asm.h
sed '/#include "hphp\/util\/assertions.h"/d' "$H/hphp/util/cycles.h" >hphp/util/cycles.h
sed -e 's/kThreads = 8/kThreads = 3/' -e "s/kItemsPerThread = 500'000/kItemsPerThread = 4/" -e 's/kBatchSize = 128/kBatchSize = 2/' "$H/hphp/util/test/concurrent-slist.cpp" >test.cpp
export C11TESTER_DIR=$B/wt-codexfix/release
export CDSPASS_PLUGIN=$C11TESTER_DIR/libCDSPass.so
compile() {
 "$1" -std=c++20 -O1 -g -I. -I"$H" -I"$G/_deps/googletest-src/googletest/include" test.cpp "$G/lib/libgtest_main.a" "$G/lib/libgtest.a" -pthread -o "$2"
}
compile clang++-21 native
compile "$B/bin/c++" c11
sed -e '1i #include "c11t-guided.h"' -e '/::insert_head(T\& item) {/a\  c11t::guided_scope op(3, \&head_, 1, 1);' -e '/::iterator::advance(bool remove) {/a\  c11t::guided_scope op(3, \&list_->head_, 1, 2, remove ? 1 : 2);' -e '/::begin() {/a\  c11t::guided_scope op(3, \&head_, 1, 3);' "$H/hphp/util/concurrent-slist.h" >hphp/util/concurrent-slist.h
export CPLUS_INCLUDE_PATH=$D/annotations
compile "$B/bin/c++" guided
cd /work
