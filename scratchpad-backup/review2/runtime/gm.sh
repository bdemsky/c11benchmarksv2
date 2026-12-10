#!/bin/bash
f=$1; shift
timeout 60 /home/bdemsky/mc/ref/genmc/build/bin/genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr --disable-ipr --disable-bam --disable-helper "$@" -- $f 2>&1 | grep -v "^$" | tail -${N:-6}
