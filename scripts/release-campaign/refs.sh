set -eu
export REBUILD=1
python3 run.py refs base 3 5 '^(halide|pcsx2|shadps4|hhvm)/|^v8/AsAtomic|^brpc/wsq|^rocksdb/DBWriteBufferManagerTest/|^clickhouse/ProfileEvents.ParentAttached' >refs.log
python3 run.py refs base 1000 1 'pcsx2/threadedfilereader' >refs-fresh.log
