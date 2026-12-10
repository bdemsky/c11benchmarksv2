#!/bin/bash
# scan_extra.sh owner/repo regex : rescan with an extra vendored-path regex -> scan3/
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
r="$1"; safe="${r//\//__}"
[ -n "$safe" ] || exit 1
d="$B/clones/$safe.t3"; out="$B/scan3/$safe.json"
rm -rf "$B/clones/$safe.t3"; mkdir -p "$d"
curl -sfL "https://codeload.github.com/$r/tar.gz/HEAD" -o "$B/clones/$safe.t3.tgz" || { echo "{\"repo\":\"$r\",\"error\":\"tarball\"}" > "$out"; exit 0; }
sha=$(gzip -dc "$B/clones/$safe.t3.tgz" | git get-tar-commit-id 2>/dev/null)
tar -xzf "$B/clones/$safe.t3.tgz" -C "$d" --no-same-owner --no-same-permissions --wildcards '*.c' '*.cc' '*.cpp' '*.cxx' '*.h' '*.hh' '*.hpp' '*.hxx' '*.inl' '*.ipp' '*.tcc' 2>/dev/null
EXTRA_VENDOR="$2" python3 -I "$B/scan_tree.py" "$r" "$d" | jq -c --arg sha "$sha" --arg ev "$2" '. + {sha:$sha, extra_vendor:$ev}' > "$out"
rm -rf "$B/clones/$safe.t3" "$B/clones/$safe.t3.tgz"
