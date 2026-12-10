#!/bin/bash
# bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... scripts/qgc/glibhb/build-efdwake.sh
# run: C11TESTER="-v1 -x1" bin/dk timeout -s KILL 60 ./efdwake  (cap memory: a lost wakeup runs away)
# also builds pipespawn (pipes to a spawned process): C11TESTER="-v1 -x1" bin/dk timeout 30 ./pipespawn
cd "$(dirname "$0")"
: "${CDSPASS_PLUGIN:?}" "${C11TESTER_DIR:?}"; export CDSPASS_PLUGIN C11TESTER_DIR
/home/bdemsky/mc/benchmarks/bin/cc -g -O1 efdwake.c -o efdwake
clang-21 -g -O1 efdwake.c -o efdwake.native -pthread
/home/bdemsky/mc/benchmarks/bin/cc -g -O1 pipespawn.c -o pipespawn
clang-21 -g -O1 pipespawn.c -o pipespawn.native -pthread
