set -eu
export C11TESTER_DIR=$B/wt-codexfix/release
export CDSPASS_PLUGIN=$C11TESTER_DIR/libCDSPass.so
for mode in c11 native; do
 export CXX=$B/bin/c++
 if [[ $mode == native ]]; then export CXX=clang++-21; fi
 mkdir -p "/work/$mode"
 for p in pcsx2 shadps4; do
  cp -r "$B/harness/$p" "/work/$mode/"
  cd "/work/$mode/$p"
  grep -v '^#' FROZEN.sha256 | sha256sum --check --quiet
  jobs=()
  for c in */build.sh; do
   (export OUT="$PWD/${c%/*}"; bash "$c") &
   jobs+=("$!")
  done
  for job in "${jobs[@]}"; do wait "$job"; done
 done
done
