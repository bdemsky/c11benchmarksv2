set -eu
cd "$(dirname "$0")"
for i in 201 202 203 204;do
 order='rc base'
 if (( i % 2 == 0 ));then order='base rc';fi
 for arm in $order;do
  BOUND=$arm bash container.sh env SAMPLE=1 FIRST_SEED=$i REBUILD=1 python3 "${BENCH_DRIVER:-/work/run.py}" paired "$arm" 1 1 .
 done
done
