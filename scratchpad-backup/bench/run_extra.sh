#!/bin/bash
B=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/bench
n=0
while IFS=$'\t' read -r r re; do
  "$B/scan_extra.sh" "$r" "$re" &
  n=$((n+1)); if [ $n -ge 6 ]; then wait -n; n=$((n-1)); fi
done < "$B/meta/extra_vendor.tsv"
wait
