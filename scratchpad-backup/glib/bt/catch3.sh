#!/bin/bash
# catch3.sh <dir> <prog...>: run prog with btsig.so; when a process passes 1 GB RSS, signal its busiest threads 5 times, then kill.
export BTDIR=$1; shift
LD_PRELOAD=$BTDIR/../btsig.so "$@" > $BTDIR/prog.out 2>&1 &
P=$!
for i in $(seq 600); do
	sleep 0.1
	kill -0 $P 2>/dev/null || { echo "exited: $(grep -c '^done' $BTDIR/prog.out)"; exit 0; }
	C=$(ps -eo pid=,rss= | awk -v m=1000000 '$2>m {print $1}' | head -1)
	if [ -n "$C" ]; then
		for k in 1 2 3 4 5; do
			for t in /proc/$C/task/*; do echo "$(awk '{print $14+$15}' $t/stat) ${t##*/}"; done | sort -rn > $BTDIR/cpu.$k
			$BTDIR/../tgk $C $(head -3 $BTDIR/cpu.$k | awk '{print $2}')
			sleep 0.5
		done
		ps -o pid,rss,etime -p $C > $BTDIR/ps; kill -9 $C $P; echo "runaway pid $C"; exit 0
	fi
done
echo timeout; kill -9 $P
