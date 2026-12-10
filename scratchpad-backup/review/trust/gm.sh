#!/bin/bash
src=$1; shift
timeout ${TMO:-60} /home/bdemsky/mc/ref/genmc/build/bin/genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr --disable-ipr --disable-bam --disable-helper "$@" -- $src 2>&1 | tail -${TAIL:-8}
