#!/bin/bash
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
n=0
while read -r r; do
  re=$(awk -F'\t' -v r="$r" '$1==r{print $2}' "$B/meta/extra_vendor.tsv")
  "$B/detail_one.sh" "$r" "$re" &
  n=$((n+1)); if [ $n -ge 6 ]; then wait -n; n=$((n-1)); fi
done < "$B/meta/detail_list.txt"
wait
