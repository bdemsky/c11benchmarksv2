#!/bin/bash
# Build GStreamer core and gst-plugins-base 1.28.2 (the image's and the host's version,
# which QGC links against) from the upstream tarballs, natively or instrumented with
# C11Tester, against the GLib of the same variant built by glib-build.sh, into
# deps/gst-c11/<variant>.
#   bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... scripts/qgc/gst-build.sh c11
#   bin/dk scripts/qgc/gst-build.sh native
# Environment: CDSPASS_PLUGIN, C11TESTER_DIR, J (default 8), FRESH=1 (wipe build dirs),
#   CDS_EXTRA_FLAGS (as in glib-build.sh, e.g. "-mllvm -cds-spin-assume=false"),
#   GST_NATIVE (regex of sources compiled without the plugin, C11TESTER_NATIVE; default none).
# Tests, examples, benchmarks, docs, introspection and NLS are off.  Core keeps libgstcheck
# (QGC links it) and its tools.  Base builds what the image's dev packages allow (auto
# features), except GL: -Dgl=disabled, so the image's libgstgl (uninstrumented) is used on
# top of these libraries.  The image has no wayland-protocols, so a libgstgl built here
# lacks the Wayland winsys, and Qt's GStreamer media plugin then fails to load
# (undefined symbol gst_gl_display_wayland_new_with_display: "No QtMultimedia backends
# found").  QGC's GL paths are off (QGC_GST_ENABLE_GPU_PATHS=OFF).
# The plugin registry for the C11Tester runs is handled by run-c11glib.sh.
set -e
V=$1
BENCH=/home/bdemsky/mc/benchmarks
VER=1.28.2
declare -A SHA=(
	[gstreamer]=ce5cd44d4ffeafdcc3dddaa072b2179c0b7cb1abf4e6c5d18d4375f8a39fe491
	[gst-plugins-base]=4db76b3619280037a4047de7d9dbb38613a4272dcc40efb333257124635a888d
)
D=$BENCH/deps/gst-c11
A=$D/archives
P=$D/$V
GL=$BENCH/deps/glib-c11/$V
J=${J:-8}
case $V in
native) export CC=clang-21 CXX=clang++-21; unset C11TESTER_NATIVE ;;
c11) export CC=$BENCH/scripts/qgc/mesonwrap/cc CXX=$BENCH/scripts/qgc/mesonwrap/c++
     : "${CDSPASS_PLUGIN:?set CDSPASS_PLUGIN}" "${C11TESTER_DIR:?set C11TESTER_DIR}"
     export CDSPASS_PLUGIN C11TESTER_DIR CDS_EXTRA_FLAGS
     if [ -n "$GST_NATIVE" ]; then export C11TESTER_NATIVE="$GST_NATIVE"; else unset C11TESTER_NATIVE; fi ;;
*) echo "usage: $0 native|c11"; exit 1 ;;
esac
[ -f $GL/lib/pkgconfig/glib-2.0.pc ] || { echo "build GLib first: scripts/qgc/glib-build.sh $V"; exit 1; }
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$GL/lib/pkgconfig
export LD_LIBRARY_PATH=$P/lib:$GL/lib	# build-time tools (glib-mkenums is Python; gst tools)
mkdir -p $A $D/src
[ -n "$FRESH" ] && rm -rf $D/build/$V $P
for p in gstreamer gst-plugins-base; do
	T=$A/$p-$VER.tar.xz
	[ -f $T ] || curl -sSfL -o $T https://gstreamer.freedesktop.org/src/$p/$p-$VER.tar.xz
	[ -f $T.sha256sum ] || curl -sSfL -o $T.sha256sum https://gstreamer.freedesktop.org/src/$p/$p-$VER.tar.xz.sha256sum
	grep -q "^${SHA[$p]}  $p-$VER.tar.xz$" $T.sha256sum || { echo "published sha256sum of $p differs from the pinned one"; exit 1; }
	echo "${SHA[$p]}  $T" | sha256sum -c -
	[ -d $D/src/$p-$VER ] || tar -C $D/src -xJf $T
	B=$D/build/$V/$p
	COMMON=(-Dtests=disabled -Dexamples=disabled -Ddoc=disabled -Dintrospection=disabled -Dnls=disabled)
	case $p in
	gstreamer) OPTS=(-Dbenchmarks=disabled -Dtools=enabled -Dcheck=enabled -Dptp-helper=disabled
	                 -Dlibunwind=disabled -Dlibdw=disabled -Dbash-completion=disabled) ;;
	gst-plugins-base) OPTS=(-Dtools=enabled -Dorc=enabled -Dgl=disabled) ;;
	esac
	if [ ! -f $B/build.ninja ]; then
		meson setup $B $D/src/$p-$VER --prefix=$P --libdir=lib --buildtype=debugoptimized \
			--wrap-mode=nodownload "${COMMON[@]}" "${OPTS[@]}"
	fi
	meson compile -C $B -j $J
	meson install -C $B --quiet
done
{
	echo "gstreamer $VER sha256 ${SHA[gstreamer]}"
	echo "gst-plugins-base $VER sha256 ${SHA[gst-plugins-base]}"
	echo "variant $V  built $(date -u +%FT%TZ)  CC=$CC  GLib $GL"
	if [ $V = c11 ]; then
		echo "CDSPASS_PLUGIN=$CDSPASS_PLUGIN sha256 $(sha256sum < $CDSPASS_PLUGIN | cut -c1-16) git $(git -C $(dirname $CDSPASS_PLUGIN) rev-parse --short HEAD 2>/dev/null)"
		echo "C11TESTER_DIR=$C11TESTER_DIR libmodel sha256 $(sha256sum < $C11TESTER_DIR/libmodel.so | cut -c1-16) git $(git -C $C11TESTER_DIR rev-parse --short HEAD 2>/dev/null)"
		echo "C11TESTER_NATIVE=${C11TESTER_NATIVE:-<none>}  CDS_EXTRA_FLAGS=${CDS_EXTRA_FLAGS:-<none>}"
	fi
	echo "plugins: $(ls $P/lib/gstreamer-1.0/*.so | xargs -n1 basename | sed 's/^libgst//; s/\.so$//' | tr '\n' ' ')"
} > $P/BUILD-INFO
cat $P/BUILD-INFO
