#!/bin/bash
# Regression tests: each file holds one or more lines
#   // EXPECT: <C11TESTER options> => <egrep pattern the output must match>
# and optionally '// CFLAGS: <flags>' (@CDSPASS@ = the plugin) and
# '// TIMEOUT: <seconds>' (default TMO).
# Usage: test/regress/run.sh [file...]   (default: every test here)
# Env: C11 (libmodel dir, default: this checkout), CDSPASS (plugin),
#      CC/CXX (default clang-21/clang++-21), TMO (seconds per run, 120).
HERE=$(cd "$(dirname "$0")" && pwd)
C11=${C11:-$(cd "$HERE/../.." && pwd)}
CDSPASS=${CDSPASS:-$C11/../c11tester-llvm/build/libCDSPass.so}
[ -f "$CDSPASS" ] || CDSPASS=/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so
SHIM=$HERE/../trust/shim
TMO=${TMO:-120}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
pass=0; fail=0
files=("$@"); [ ${#files[@]} -eq 0 ] && files=("$HERE"/*.c "$HERE"/*.cc)
for f in "${files[@]}"; do
	[ -f "$f" ] || continue
	exe=$W/$(basename "$f").exe
	# @CDSPASS@ in CFLAGS: the plugin, for -Xclang -load before -mllvm options
	flags=$(sed -n 's|^// CFLAGS: ||p' "$f" | sed "s|@CDSPASS@|$CDSPASS|g")
	# C uses the GenMC shim (genmc.h); C++ uses the standard library's own
	# <atomic>, which the pass instruments
	case "$f" in
	*.cc) cc="${CXX:-clang++-21} -std=c++20";;
	*) cc="${CC:-clang-21} -I $SHIM -include $SHIM/genmc.h -I $C11/include";;
	esac
	if ! $cc -O1 -g -fpass-plugin="$CDSPASS" $flags "$f" -o "$exe" -L"$C11" -lmodel -lpthread \
			-Wno-everything 2> "$W/cc.err"; then
		echo "FAIL $(basename "$f"): compile"; head -5 "$W/cc.err"; fail=$((fail+1)); continue
	fi
	while IFS= read -r line; do
		opts=${line%% => *}; pat=${line#* => }
		t=$(sed -n 's|^// TIMEOUT: ||p' "$f"); t=${t:-$TMO}
		out=$(cd "$W" && LD_LIBRARY_PATH=$C11 C11TESTER="$opts" timeout -s KILL $t "$exe" 2>&1)
		if echo "$out" | grep -Eq -- "$pat"; then pass=$((pass+1))
		else echo "FAIL $(basename "$f") [$opts]: no match for /$pat/"; echo "$out" | grep -E "TruSt:|buggy|Total|BUG" | head -6; fail=$((fail+1)); fi
	done < <(sed -n 's|^// EXPECT: ||p' "$f")
done
echo "regress: $pass passed, $fail failed"
[ $fail -eq 0 ]
