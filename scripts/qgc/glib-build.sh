#!/bin/bash
# Build GLib 2.88.0 (the version of the image's libglib2.0-0t64 2.88.0-1ubuntu0.1,
# which QGC's GStreamer 1.28.2 and Qt link against) from the upstream tarball,
# natively or instrumented with C11Tester, into deps/glib-c11/<variant>.
#   bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... scripts/qgc/glib-build.sh c11
#   bin/dk scripts/qgc/glib-build.sh native
# (bin/dk does not pass CDSPASS_PLUGIN/C11TESTER_DIR through by itself, hence `env`.)
# Environment:
#   CDSPASS_PLUGIN  CDSPass plugin (bin/cc default: ../c11tester-llvm/build/libCDSPass.so)
#   C11TESTER_DIR   directory of libmodel.so to link against (bin/cc default: ../c11tester)
#   J               build jobs (default 8)
#   CDS_EXTRA_FLAGS extra compiler flags for every compile (mesonwrap/cc), e.g.
#                   "-mllvm -cds-spin-assume=false" when the plugin emits cds_spin_begin/
#                   cds_spin_end and the libmodel lacks them (wt-fix-pass 2887a9e vs wt-fix-prim)
#   GLIB_NATIVE     regex of sources to compile without the plugin (C11TESTER_NATIVE);
#                   default: none.  Record every exclusion in status/qgc.md.
# Re-running reuses the meson build dir; FRESH=1 wipes it first (do that after
# changing the plugin or libmodel: ninja does not track them).
# Tests, docs, man pages, introspection data, sysprof and NLS (no xgettext in the
# image; only message translations) are off.  The GIO module
# directory is the prefix's own (empty), so no system GIO module (dconf, gvfs, ...)
# is loaded into an instrumented libgio.
set -e
V=$1
BENCH=/home/bdemsky/mc/benchmarks
VER=2.88.0
SHA=3546251ccbb3744d4bc4eb48354540e1f6200846572bab68e3a2b7b2b64dfd07
D=$BENCH/deps/glib-c11
A=$D/archives
SRC=$D/src/glib-$VER
B=$D/build/$V
P=$D/$V
J=${J:-8}
case $V in
native) export CC=clang-21 CXX=clang++-21; unset C11TESTER_NATIVE ;;
c11) export CC=$BENCH/scripts/qgc/mesonwrap/cc CXX=$BENCH/scripts/qgc/mesonwrap/c++
     : "${CDSPASS_PLUGIN:?set CDSPASS_PLUGIN}" "${C11TESTER_DIR:?set C11TESTER_DIR}"
     export CDSPASS_PLUGIN C11TESTER_DIR CDS_EXTRA_FLAGS
     if [ -n "$GLIB_NATIVE" ]; then export C11TESTER_NATIVE="$GLIB_NATIVE"; else unset C11TESTER_NATIVE; fi ;;
*) echo "usage: $0 native|c11"; exit 1 ;;
esac
mkdir -p $A $D/src
T=$A/glib-$VER.tar.xz
[ -f $T ] || curl -sSfL -o $T https://download.gnome.org/sources/glib/${VER%.*}/glib-$VER.tar.xz
[ -f $A/glib-$VER.sha256sum ] || curl -sSfL -o $A/glib-$VER.sha256sum https://download.gnome.org/sources/glib/${VER%.*}/glib-$VER.sha256sum
grep -q "^$SHA  glib-$VER.tar.xz$" $A/glib-$VER.sha256sum || { echo "published sha256sum differs from the pinned one"; exit 1; }
echo "$SHA  $T" | sha256sum -c - || exit 1
[ -d $SRC ] || tar -C $D/src -xJf $T
[ -n "$FRESH" ] && rm -rf $B $P
if [ ! -f $B/build.ninja ]; then
	meson setup $B $SRC --prefix=$P --libdir=lib --buildtype=debugoptimized \
		--wrap-mode=nodownload \
		-Dtests=false -Dinstalled_tests=false -Ddocumentation=false -Dman-pages=disabled \
		-Dintrospection=disabled -Dsysprof=disabled -Dglib_debug=disabled \
		-Dselinux=enabled -Dlibmount=enabled -Dxattr=true -Dnls=disabled
fi
meson compile -C $B -j $J
meson install -C $B --quiet
{
	echo "glib $VER sha256 $SHA"
	echo "variant $V  built $(date -u +%FT%TZ)  CC=$CC"
	if [ $V = c11 ]; then
		echo "CDSPASS_PLUGIN=$CDSPASS_PLUGIN sha256 $(sha256sum < $CDSPASS_PLUGIN | cut -c1-16) git $(git -C $(dirname $CDSPASS_PLUGIN) rev-parse --short HEAD 2>/dev/null)"
		echo "C11TESTER_DIR=$C11TESTER_DIR libmodel sha256 $(sha256sum < $C11TESTER_DIR/libmodel.so | cut -c1-16) git $(git -C $C11TESTER_DIR rev-parse --short HEAD 2>/dev/null)"
		echo "C11TESTER_NATIVE=${C11TESTER_NATIVE:-<none>}  CDS_EXTRA_FLAGS=${CDS_EXTRA_FLAGS:-<none>}"
	fi
} > $P/BUILD-INFO
cat $P/BUILD-INFO
