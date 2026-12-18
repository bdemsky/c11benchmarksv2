#!/bin/bash
# build.sh <source dir> <output dir> <c11|native>
#   TOOL  C11Tester tool directory (bin/cc, bin/c++, libmodel.so); needed for c11
#   JOBS  parallel compile jobs (default 8)
# Configures and builds in a CMake work directory next to the output directory
# (<output dir>/../../cmake-<kind>, or CMAKE_WORK), inside the c11bench container,
# then copies the workload binaries into <output dir>.
set -e
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd "$1" && pwd)"; mkdir -p "$2"; OUT="$(cd "$2" && pwd)"; KIND="$3"
case "$KIND" in
  c11) [ -x "${TOOL:?set TOOL to the C11Tester tool directory}/bin/c++" ] || { echo "no $TOOL/bin/c++" >&2; exit 2; }
       export TOOL="$(cd "$TOOL" && pwd)" ;;
  native) ;;
  *) echo "kind must be c11 or native" >&2; exit 2 ;;
esac
WORK="${CMAKE_WORK:-$(dirname "$(dirname "$OUT")")/cmake-$KIND}"
mkdir -p "$WORK"; WORK="$(cd "$WORK" && pwd)"
cd "$WORK"
# the build sees fixed paths (/w/src, /w/cmake, /w/out), so no build-machine path ends up in
# the binaries (debug info, __FILE__, lambda names)
DK_OPTS="-v $SRC:/w/src -v $WORK:/w/cmake -v $OUT:/w/out" "$HERE/dk" bash "$HERE/build-in.sh" /w/src /w/out "$KIND" /w/cmake
echo "built $OUT ($KIND)"
