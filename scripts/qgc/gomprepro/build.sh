#!/bin/bash
cd "$(dirname "$0")"
/home/bdemsky/mc/benchmarks/bin/cc -g gomp.c -o gomp -Wl,--no-as-needed -lgomp
