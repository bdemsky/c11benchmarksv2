set -eu
export REBUILD=1
sha256sum "$B"/{wt-codexfix/release,lib-next}/libmodel.so /work/rc6/c11tester/libmodel.so
python3 run.py ship rc 3 7 '^(?!tracy/|halide/|qgc/|v8/(?!AsAtomic))' > ship.log
python3 run.py ship rc 1000 1 'pcsx2/threadedfilereader' >ship-tfr.log
python3 run.py ship rc 1 3 '^v8/(?!AsAtomic)' >ship-cage.log
