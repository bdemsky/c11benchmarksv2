set -eu
export REBUILD=1
python3 run.py ship mc 1 2 '^(pcsx2|shadps4)/' >ship-mc.log &
pid=$!
python3 run.py ship rc 3 1 '^tracy/' >ship-tracy.log
python3 run.py ship rc 3 4 '^(halide|qgc)/' >ship-h.log
wait "$pid"
