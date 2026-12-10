#!/bin/bash
# Summarize C11Tester run logs: executions, passes, bug lines, race sites.
for f in "$@"; do
  echo "== $(basename $f)"
  grep -E "^Number of|^Total executions|rc=" $f | tr '\n' ' '; echo
  echo "  gtest: PASSED=$(grep -c '\[  PASSED  \]' $f) FAILED=$(grep -c '\[  FAILED  \]' $f) Check-failed=$(grep -c 'Check failed' $f)"
  grep -E "\[BUG\]|Data race|Deadlock|Assertion|killed by signal|aborted|SIGSEGV|Segmentation" $f | sed 's/0x[0-9a-f]*/0x?/g' | sort | uniq -c | sort -rn | head -8
done
