#!/bin/bash
# Build the tracy client workload (tests/tracy/test.cpp, size-reduced) from a source tree.
# usage: build.sh <tracy source dir> <output dir> <c11|native>
#   TOOL   C11Tester tool directory (has bin/c++, libmodel.so); needed for c11
#   ITERS  loop bound of the size-reduced test (default 2)
# Output: <output dir>/test_small (the program) and test_small.cpp (the generated workload).
set -e
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$(cd "$1" && pwd)"; OUT="$2"; KIND="$3"; ITERS=${ITERS:-2}
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
case "$KIND" in
  c11) CXX="${TOOL:?set TOOL to the C11Tester tool directory}/bin/c++" ;;
  native) CXX=clang++-21 ;;
  *) echo "kind must be c11 or native" >&2; exit 2 ;;
esac
# kernel tracing, sampling, crash handlers, frame images, broadcast and callstacks off
DEFS="-DTRACY_ENABLE -DTRACY_NO_SAMPLING -DTRACY_NO_SYSTEM_TRACING -DTRACY_NO_CONTEXT_SWITCH \
 -DTRACY_NO_CRASH_HANDLER -DTRACY_NO_FRAME_IMAGE -DTRACY_NO_BROADCAST -DTRACY_ONLY_LOCALHOST \
 -DTRACY_NO_CALLSTACK -DTEST_ITERS=$ITERS"
python3 -I "$HERE/make_test_small.py" "$SRC/tests/tracy/test.cpp" "$OUT/test_small.cpp"
cd "$OUT"
# debug info and __FILE__ name src/... and build/<kind>/..., not this machine's paths
DEFS="$DEFS -ffile-prefix-map=$SRC=src -ffile-prefix-map=$OUT=build/$KIND"
$CXX -std=c++17 -O2 -g $DEFS -I"$SRC/public" -c "$SRC/public/TracyClient.cpp" -o TracyClient.o
$CXX -std=c++17 -O2 -g $DEFS -I"$SRC/public" -I"$SRC/tests/tracy" -c test_small.cpp -o test_small.o -Wno-unused-function
$CXX -rdynamic test_small.o TracyClient.o -o test_small -lpthread -ldl
rm -f test_small.o TracyClient.o
cp "$SRC/tests/tracy/image.jpg" . 2>/dev/null || true
echo "built $OUT/test_small ($KIND)"
