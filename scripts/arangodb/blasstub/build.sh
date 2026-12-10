#!/bin/bash
# Native (uninstrumented) stub archive; run inside bin/dk.
cd /home/bdemsky/mc/benchmarks/scripts/arangodb/blasstub && clang-21 -O1 -c blasstub.c -o blasstub.o && ar rcs libblasstub.a blasstub.o
