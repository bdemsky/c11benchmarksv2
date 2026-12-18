#!/bin/bash
# usage: run.sh prog opts
ulimit -v 8000000; export TMPDIR=/home/bdemsky/mc/g65/rev65
C11TESTER="$2" timeout -s KILL 120 ./$1 2>&1 | grep -E 'Executions with race|Data race detected|BUG|Number of (complete|buggy)|Total exec|Deadlock|Livelock|TruSt: complete' | sort | uniq -c | head -12
