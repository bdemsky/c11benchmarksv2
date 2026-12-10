#!/bin/bash
# mass-compile GenMC tests and regress tests at O0..O3 with the plugin; log failures
S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/pass
C11=/home/bdemsky/mc/benchmarks/wt-review3
P=/home/bdemsky/mc/benchmarks/wt-review3-llvm/build/libCDSPass.so
SHIM=$C11/test/trust/shim
G=/home/bdemsky/mc/ref/genmc
mkdir -p $S/mass; : > $S/mass/list
find $G/tests -path "*/variants/*.c" -o -name "*.cpp" -o -name "*.cc" > $S/mass/list
ls $C11/test/regress/*.c $C11/test/regress/*.cc >> $S/mass/list
one() {
  f=$1; O=$2
  d=$(dirname $f)
  case "$f" in *.cc|*.cpp) cc="clang++-21 -std=c++20";; *) cc="clang-21 -I $SHIM -include $SHIM/genmc.h -I $C11/include";; esac
  o=$(mktemp -p $S/mass XXXXXX.o)
  s=$(date +%s.%N)
  fl=$(sed -n 's|^// CFLAGS: ||p' "$f" | sed "s|@CDSPASS@|$P|g")
  if ! timeout 120 $cc $O -g -fpass-plugin=$P $fl -I $d -I $d/.. -c $f -o $o -Wno-everything 2> $o.err && ! timeout 120 $cc $O -g -fpass-plugin=$P $fl -DN=2 -I $d -I $d/.. -c $f -o $o -Wno-everything 2> $o.err; then
     if grep -q "CDSPass\|PLEASE submit\|Stack dump\|verif\|does not dominate\|LLVM ERROR" $o.err || [ $? = 124 ]; then echo "PASSFAIL $O $f"; head -5 $o.err; else echo "srcfail $O $f"; fi
  fi
  e=$(date +%s.%N); awk -v s=$s -v e=$e -v f="$f" -v O=$O 'BEGIN{ if (e-s > 10) print "SLOW", e-s, O, f }'
  rm -f $o $o.err
}
export -f one; export S C11 P SHIM G
for O in -O0 -O1 -O2 -O3; do cat $S/mass/list | xargs -P 3 -I{} bash -c "one {} $O"; done > $S/mass/log 2>&1
echo done >> $S/mass/log
