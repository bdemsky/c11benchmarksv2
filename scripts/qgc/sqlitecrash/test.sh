#!/bin/bash
# interesting if CDSPass (default<O2> pipeline) emits IR that fails the verifier with a dominance error
opt-21 -load-pass-plugin /home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so -passes='default<O2>' "$1" -o /dev/null 2>&1 | grep -q "does not dominate"
