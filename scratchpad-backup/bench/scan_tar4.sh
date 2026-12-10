#!/bin/bash
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
r="$1"; safe="${r//\//__}"; d="$B/clones/$safe.t4"; out="$B/scan4/$safe.json"; [ -s "$out" ] && ! grep -q error "$out" && exit 0
mkdir "$B/locks4/$safe" 2>/dev/null || exit 0
rm -rf "$d"; mkdir -p "$d"
if ! timeout 1500 curl -sfL "https://codeload.github.com/$r/tar.gz/HEAD" -o "$d.tgz"; then echo "{\"repo\":\"$r\",\"error\":\"tarball\"}" > "$out"; rm -rf "$d" "$d.tgz"; exit 0; fi
sha=$(gzip -dc "$d.tgz" | git get-tar-commit-id 2>/dev/null)
tar -xzf "$d.tgz" -C "$d" --no-same-owner --no-same-permissions --wildcards \
  '*.c' '*.cc' '*.cpp' '*.cxx' '*.c++' '*.h' '*.hh' '*.hpp' '*.hxx' '*.h++' '*.inl' '*.ipp' '*.tcc' '*CMakeLists.txt' '*meson.build' '*configure.ac' '*configure.in' '*/BUILD' '*BUILD.bazel' '*WORKSPACE' '*MODULE.bazel' '*BUILD.gn' '*SConstruct' '*build.zig' '*xmake.lua' '*premake*' '*Makefile' '*GNUmakefile' '*Makefile.am' '*.pro' '*.vcxproj' 2>/dev/null
ev=$(awk -F'\t' -v r="$r" '$1==r{print $2}' "$B/meta/extra_vendor.tsv")
EXTRA_VENDOR="$ev" python3 -I "$B/scan_tree.py" "$r" "$d" | jq -c --arg sha "$sha" --arg ev "$ev" '. + {sha:$sha, via:"tarball", extra_vendor:$ev}' > "$out.tmp" && mv "$out.tmp" "$out"
rm -rf "$d" "$d.tgz"
