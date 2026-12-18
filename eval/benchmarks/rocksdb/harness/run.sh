#!/bin/bash
# run.sh <build dir> [workload...]
# Runs the named workloads (default: all, see workloads.tsv) one after the other, each in the
# container, with the C11TESTER options from the environment (-x N applies to each workload).
# Outputs of workload W: W.out in the current directory; a --result-file / --record-findings
# name in C11TESTER is prefixed with "W." per workload, and a merged result file is written.
# TMO: seconds per workload (default 1200). Exit status: nonzero if any workload's was.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 -I "$HERE/runw.py" "$HERE" "$@"
