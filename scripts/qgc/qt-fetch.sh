#!/bin/bash
# Fetch the Qt 6.12.x (default 6.12.0, the version QGC pins) submodule source archives QGC needs from download.qt.io
# and verify each against the SHA-256 published next to it (mirrorbrain .sha256)
# and the md5sums-$V.txt of the release directory.
set -e
V=${QT_VERSION:-6.12.0}
B=https://download.qt.io/official_releases/qt/6.12/$V/submodules
A=/home/bdemsky/mc/benchmarks/deps/qt612/archives
MODS="qtbase qtshadertools qtdeclarative qtsvg qtimageformats qtserialport qtwebsockets
qthttpserver qtpositioning qtlocation qtsensors qtspeech qtmultimedia qtconnectivity
qtquicktimeline qtquick3d qtgraphs qtscxml qttools"
mkdir -p $A; cd $A
curl -sSfL -o md5sums-$V.txt $B/md5sums.txt
for m in $MODS; do
  f=$m-everywhere-src-$V.tar.xz
  [ -f $f ] || curl -sSfL -o $f $B/$f
  sha=$(curl -sSfL $B/$f.sha256 | awk '{print $1}')
  echo "$sha  $f" | sha256sum -c -
  grep " $f\$" md5sums-$V.txt | md5sum -c -
  echo "$sha  $f" >> sha256sums-$V.txt
done
sort -u -o sha256sums-$V.txt sha256sums-$V.txt
