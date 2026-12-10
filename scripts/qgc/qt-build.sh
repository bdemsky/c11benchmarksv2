#!/bin/bash
# Build Qt 6.12.0 (the version QGC pins; 6.12.1 changed a private QtMultimedia API QGC overrides, see status/qgc.md) (only the modules QGroundControl needs) from the official
# submodule archives (fetched and checksum-verified by qt-fetch.sh).
#   bin/dk scripts/qgc/qt-build.sh native [module...]   clang-21, uninstrumented
#   bin/dk scripts/qgc/qt-build.sh c11    [module...]   bin/cc, bin/c++ (CDSPass + libmodel)
# Installs into deps/qt612/<variant>; build trees in deps/qt612/build/<variant>/<module>.
# The c11 variant is a "cross" build whose host tools (moc, rcc, qmlcachegen, qsb,
# lrelease, ...) come from the native install (QT_HOST_PATH), so no build step runs
# an instrumented tool.  At most 8 compile jobs.
set -e
VARIANT=$1; shift
V=6.12.0
Q=/home/bdemsky/mc/benchmarks/deps/qt612
BENCH=/home/bdemsky/mc/benchmarks
PREFIX=$Q/$VARIANT
J=${J:-8}
ALL="qtbase qtshadertools qtsvg qtimageformats qtdeclarative qtserialport qtwebsockets
qthttpserver qtpositioning qtlocation qtsensors qtmultimedia qtspeech qtconnectivity
qtquicktimeline qtquick3d qtgraphs qtscxml qttools"
MODS=${*:-$ALL}

case $VARIANT in
native)
	CC=clang-21; CXX=clang++-21
	BASEOPTS=(-release)
	HOSTOPTS=()
	;;
c11)
	CC=$BENCH/bin/cc; CXX=$BENCH/bin/c++
	# debug info so race reports inside Qt have file:line
	BASEOPTS=(-release -force-debug-info -qt-host-path $Q/native)
	HOSTOPTS=(-DQT_HOST_PATH=$Q/native -DQT_HOST_PATH_CMAKE_DIR=$Q/native/lib/cmake)
	# qttools only provides host tools (lrelease etc.), taken from native
	MODS=${MODS//qttools/}
	# Instrumentation exceptions (see status/qgc.md):
	#  sqlite3.c: CDSPass emits IR that fails the verifier ("Instruction does not
	#  dominate all uses", fts5SnippetFunction) and clang then crashes in the
	#  register allocator; repro in scripts/qgc/sqlitecrash.
	export C11TESTER_NATIVE='3rdparty/sqlite/sqlite3\.c$'
	;;
*) echo "usage: $0 native|c11 [module...]"; exit 1 ;;
esac

COMMON=(-DCMAKE_C_COMPILER=$CC -DCMAKE_CXX_COMPILER=$CXX -DBUILD_WITH_PCH=OFF
	-DQT_BUILD_EXAMPLES=OFF -DQT_BUILD_TESTS=OFF -DQT_BUILD_BENCHMARKS=OFF)

# per-module CMake feature switches (identical in both variants)
modopts() {
	case $1 in
	qtquick3d) echo -DFEATURE_quick3d_assimp=OFF -DFEATURE_system_assimp=OFF ;;
	qtmultimedia) echo -DFEATURE_ffmpeg=OFF -DFEATURE_gstreamer=ON -DFEATURE_gstreamer_photography=OFF ;;
	qttools) echo -DFEATURE_assistant=OFF -DFEATURE_designer=OFF -DFEATURE_distancefieldgenerator=OFF \
		-DFEATURE_pixeltool=OFF -DFEATURE_qdoc=OFF -DFEATURE_clang=OFF -DFEATURE_qtdiag=OFF \
		-DFEATURE_qtplugininfo=OFF -DFEATURE_qdbus=OFF -DFEATURE_linguist=ON ;;
	esac
}

# Qt Multimedia's GStreamer backend needs gstreamer-play-1.0 (Ubuntu package
# libgstreamer-plugins-extra1.0-dev), which the image lacks: vendored in deps/gst-play-dev.
export PKG_CONFIG_PATH=$BENCH/deps/gst-play-dev/root/usr/lib/x86_64-linux-gnu/pkgconfig

for m in $MODS; do
	SRC=$Q/src/$m-everywhere-src-$V
	B=$Q/build/$VARIANT/$m
	mkdir -p $B; cd $B
	echo "=== $VARIANT $m $(date)"
	if [ ! -f build.ninja ]; then
		if [ $m = qtbase ]; then
			# configure line (qtbase)
			$SRC/configure -prefix $PREFIX "${BASEOPTS[@]}" -opensource -confirm-license \
				-nomake examples -nomake tests -no-pch -qt-harfbuzz -qt-sqlite \
				-- "${COMMON[@]}"
		else
			# configure line (other modules)
			$PREFIX/bin/qt-configure-module $SRC -- "${COMMON[@]}" "${HOSTOPTS[@]}" $(modopts $m)
		fi
	fi
	cmake --build . -j$J
	cmake --install .
done
echo "=== done $VARIANT $(date)"
