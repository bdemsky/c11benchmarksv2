#!/bin/bash
# mine_history.sh owner/repo [subpath-regex]: commit-only clone, count commits whose message matches fixed regexes.
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
r="$1"; safe="${r//\//__}"; d="$B/hist/$safe.git"; out="$B/hist/$safe.txt"
[ -s "$out" ] && exit 0
export GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.version GIT_CONFIG_VALUE_0=0
[ -d "$d" ] || timeout 1800 git -c protocol.version=0 clone -q --bare --filter=tree:0 "https://github.com/$r" "$d" 2>/dev/null || { echo "ERROR clone" > "$out"; exit 0; }
cd "$d"
ORD='memory[ _-]?order|memory[ _-]?ordering|memory barrier|\bfence\b|\b(acquire|release)[ -](semantic|load|store|barrier|order)|\brelaxed\b|seq_?cst|reorder'
RACE='data[ -]race|race condition|\bracy\b|\brace\b|TSAN|ThreadSanitizer|thread[ -]sanitizer|helgrind|lock[ -]free'
total=$(git rev-list --count HEAD)
nord=$(git log --format=%H -E -i --grep="$ORD" | wc -l)
nrace=$(git log --format=%H -E -i --grep="$RACE" | wc -l)
first=$(git log --reverse --format=%cs | head -1)
{ echo "TOTAL $total FIRST $first ORD $nord RACE $nrace"
  git log --format='%h %cs %s' -E -i --grep="$ORD" | head -60 | sed 's/^/ORD /'
  git log --format='%h %cs %s' -E -i --grep="$RACE" | head -60 | sed 's/^/RACE /'
} > "$out"
