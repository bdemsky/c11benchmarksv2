#!/bin/bash
# threadedfilereader writes its image before the first pthread_create and unlinks it
# after the model finishes, so only the first execution in a process is valid.
# Run N fresh processes with -x1 each (C11Tester seeds from the clock).
N=${1:-1000}
cd "$(dirname "$0")"
pass=0; fail=0
for i in $(seq 1 $N); do
  C11TESTER="-x1" timeout -s KILL 60 threadedfilereader/harness > tfr_loop/$i.out 2>&1
  if grep -q 'Number of buggy executions: 0' tfr_loop/$i.out && ! grep -q 'race\|BUG' tfr_loop/$i.out; then pass=$((pass+1)); rm tfr_loop/$i.out; else fail=$((fail+1)); fi
done
echo "pass=$pass fail=$fail"
