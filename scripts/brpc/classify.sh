#!/bin/bash
# Usage: classify.sh LOG...  -- lists each distinct race site (first frame after
# libmodel in "Race detected at location") with source line, and the count.
# Run inside bin/dk (needs addr2line/nm); binaries in src/brpc/build-c11/test.
T=/home/bdemsky/mc/benchmarks/src/brpc/build-c11/test
for log in "$@"; do
  awk '/Race detected at location/{f=1;next} f && !/libmodel/ {print; f=0}' "$log"
done | sed 's/ \[0x[0-9a-f]*\]$//' | sort | uniq -c | while read n frame; do
  obj=${frame%%(*}; inner=${frame#*(}; inner=${inner%)}
  [ "${obj#./}" != "$obj" ] && obj=$T/${obj#./}
  sym=${inner%+*}; off=${inner##*+}
  if [ -z "$sym" ]; then a=$((off-1)); else
    base=$(nm "$obj" 2>/dev/null | awk -v s="$sym" '$3==s{print $1; exit}'); a=$((0x$base+off-1)); fi
  printf '%4d  %s\n      %s\n' "$n" "$(echo "$sym" | c++filt)" "$(addr2line -iCe "$obj" $(printf '%x' $a) | tr '\n' ' ' | sed "s#/home/bdemsky/mc/benchmarks/src/brpc/##g")"
done
