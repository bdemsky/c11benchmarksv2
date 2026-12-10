#!/bin/bash
# detail_one.sh owner/repo [extra_vendor_regex] -> detail/<safe>.json
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
r="$1"; safe="${r//\//__}"
[ -n "$safe" ] || exit 1
mkdir -p "$B/detail" "$B/clones/$safe.d4"
out="$B/detail/$safe.json"
[ -s "$out" ] && exit 0
curl -sfL "https://codeload.github.com/$r/tar.gz/HEAD" -o "$B/clones/$safe.d4.tgz" || { echo "{\"repo\":\"$r\",\"error\":\"tarball\"}" > "$out"; exit 0; }
tar -xzf "$B/clones/$safe.d4.tgz" -C "$B/clones/$safe.d4" --no-same-owner --no-same-permissions --wildcards '*.c' '*.cc' '*.cpp' '*.cxx' '*.h' '*.hh' '*.hpp' '*.hxx' '*.inl' '*.ipp' 2>/dev/null
python3 -I "$B/detail.py" "$r" "$B/clones/$safe.d4" "$2" > "$out"
rm -rf "$B/clones/$safe.d4" "$B/clones/$safe.d4.tgz"
