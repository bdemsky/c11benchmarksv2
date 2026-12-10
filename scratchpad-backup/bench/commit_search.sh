#!/bin/bash
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
for r in "$@"; do s=${r//\//__}
  [ -s $B/commits/$s.ord.json ] || { curl -s "https://api.github.com/search/commits?q=repo:$r+%22memory+order%22+OR+memory_order+OR+%22memory+ordering%22+OR+%22memory+barrier%22&per_page=100" > $B/commits/$s.ord.json; sleep 7; }
  [ -s $B/commits/$s.race.json ] || { curl -s "https://api.github.com/search/commits?q=repo:$r+%22data+race%22+OR+%22race+condition%22+OR+tsan+OR+ThreadSanitizer&per_page=100" > $B/commits/$s.race.json; sleep 7; }
  [ -s $B/commits/$s.issues.json ] || { curl -s "https://api.github.com/search/issues?q=repo:$r+%22data+race%22+OR+tsan+OR+ThreadSanitizer+OR+%22memory+order%22&per_page=1" > $B/commits/$s.issues.json; sleep 7; }
done
