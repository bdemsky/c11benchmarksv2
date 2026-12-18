#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${B:?Set B to the benchmark repo with the pinned application builds}"
export B REBUILD=1
if [[ -e ship || -e refs || -e rc6 ]]; then
 echo 'Use a fresh copy of these scripts for each comparison.' >&2
 exit 1
fi
mkdir rc6
tar xzf "$1" -C rc6
(cd rc6/c11tester; sha256sum --quiet -c SHA256SUMS)
export BOUND=rc
bash container.sh bash -ec 'bash frozen.sh; bash halide.sh; bash hhvm.sh; bash wsq.sh; python3 guided-build.py; python3 catbuild.py; python3 v8base.py'
# Exercise both the fixed RPATH and RUNPATH binaries with the intended runtime.
bash container.sh bash runrelease.sh
bash container.sh bash additional.sh
bash container.sh bash directed.sh
bash container.sh bash compare.sh
bash container.sh bash bounded.sh
unset BOUND
bash container.sh bash -ec '
 export REBUILD=1
 python3 run.py refs native,base 3 6 "^(?!tracy/)"
 python3 run.py refs native,base 3 1 "^tracy/"
 python3 run.py refs base 1000 1 "pcsx2/threadedfilereader"
'
bash paired.sh >paired.log
python3 report.py
