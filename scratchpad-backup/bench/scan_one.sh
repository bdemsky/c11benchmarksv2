#!/bin/bash
# scan_one.sh owner/repo : sparse shallow clone of source+build files only, scan, delete.
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
r="$1"; safe="${r//\//__}"; d="$B/clones/$safe"; out="$B/scan/$safe.json"
[ -s "$out" ] && exit 0
mkdir "$B/locks/$safe" 2>/dev/null || exit 0
rm -rf "$d"
export GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.version GIT_CONFIG_VALUE_0=0
if ! timeout 900 git -c protocol.version=0 clone -q --depth 1 --filter=blob:none --no-checkout "https://github.com/$r" "$d" 2>"$B/scan/$safe.err"; then echo "{\"repo\":\"$r\",\"error\":\"clone\"}" > "$out"; rm -rf "$d"; exit 0; fi
cd "$d" || exit 0
git sparse-checkout set --no-cone '*.c' '*.cc' '*.cpp' '*.cxx' '*.c++' '*.h' '*.hh' '*.hpp' '*.hxx' '*.h++' '*.inl' '*.ipp' '*.tcc' 'CMakeLists.txt' 'meson.build' 'configure.ac' 'configure.in' 'BUILD' 'BUILD.bazel' 'WORKSPACE' 'MODULE.bazel' 'BUILD.gn' 'SConstruct' 'build.zig' 'xmake.lua' 'premake*' 'Makefile' 'GNUmakefile' 'Makefile.am' '*.pro' '*.vcxproj' 2>>"$B/scan/$safe.err"
if ! timeout 1500 git checkout -q 2>>"$B/scan/$safe.err"; then echo "{\"repo\":\"$r\",\"error\":\"checkout\"}" > "$out"; cd /; rm -rf "$d"; exit 0; fi
sha=$(git rev-parse HEAD)
python3 -I "$B/scan_tree.py" "$r" "$d" | jq -c --arg sha "$sha" '. + {sha:$sha}' > "$out.tmp" && mv "$out.tmp" "$out"
cd /; rm -rf "$d"
