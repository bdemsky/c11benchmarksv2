set -eu
export C11=$B/wt-codexfix/release
export C11TESTER_DIR=$C11 CDSPASS_PLUGIN=$C11/libCDSPass.so
src=$B/scripts/brpc/interactive/wsq_window.cc
compile() {
 "$1" --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -std=c++17 -O1 -g -I "$B/src/brpc/src" "$2" -o "$3" -lpthread
}
compile clang++-21 "$src" wsq-native
compile "$B/bin/c++" "$src" wsq-c11
sed -e '1i #include "c11t-guided.h"' -e '/^    if (q.steal/s/if (q.steal(\&v))/c11t::guided_scope op(5, \&q, 1, 1); bool ok=q.steal(\&v); op.outcome(ok ? 1 : 2); if (ok)/' -e 's/    if (q.pop(\&v)) seen\[v\]++;/    { c11t::guided_scope op(5, \&q, 1, 2); bool ok=q.pop(\&v); op.outcome(ok ? 1 : 2); if (ok) seen[v]++; }/' -e 's/    q.push(\([12]\));/    { c11t::guided_scope op(5, \&q, 1, 3); q.push(\1); }/' "$src" >wsq.cc
cp "$C11/include/c11t-guided.h" .
compile "$B/bin/c++" wsq.cc wsq
