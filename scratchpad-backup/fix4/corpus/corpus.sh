#!/bin/bash
cd /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4/corpus
export TMPDIR=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4/corpus/tmpfiles
python3 -I compare-new.py -j 6 --timeout 120 --tmp /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4/corpus/tmpnew /home/bdemsky/mc/ref/genmc/tests/correct > corpus-new.txt 2>&1
python3 -I compare-base.py -j 6 --timeout 120 --tmp /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4/corpus/tmpbase /home/bdemsky/mc/ref/genmc/tests/correct > corpus-base.txt 2>&1
