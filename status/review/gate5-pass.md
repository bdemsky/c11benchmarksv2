# Gate review: fix5-pass (CDSPass, `git diff ae44793..fix5-pass`)

Commits: f9756ac (volatile accesses left native count as "left native": the loop is not marked)
and d4952fc (the non-strict CAS-retry rule now needs `casRetryEntryOK`). Plugin
`wt-fix5-pass/build/libCDSPass.so` (built from d4952fc). Runtime `wt-next`.
Scratch and reproducers: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate5pass/`
(`$G`). `$G/run.sh` is the round-5 helper pointed at the new plugin. All runs used
`ulimit -v 8000000` and `timeout -s KILL 120`.

## Result: no significant problems (0 major, 0 minor)

## Round-5 findings: fixed

- #1 (casr3, the `if (cur != seen)` escape): `$G/run.sh casr3.c O1|O2 -g` and `casr3.cc O2`:
  marks 0, `[BUG] Abort`, buggy 1 (it was complete 2, blocked 2, buggy 0).
  casr2.c O1/O2 and casr2.cc O2 (a store between the load and the loop): the CAS loop is no
  longer marked (the 1 mark left is the other thread's `ready` spin), `[BUG] Abort`, buggy 1.
- #2 (vw2.c, a spin loop that polls a 16-byte volatile): marks 0. The run now stops at the
  event bound (INCOMPLETE) instead of reporting a false deadlock, which is the intended
  outcome (as in regress pass-volatile-wide-loop.c). `atomicLeftNative` now agrees with
  `instrumentVolatile`: both use the same size test (1/2/4/8 bytes) and the same
  `isIntOrPtrOrFP` test.

## Soundness of the new CAS-retry rule

What the rule needs: each value the expected-value phi P takes from outside the loop is a
load whose only use is P, possibly through single-use casts. `phiRelated` already requires
that load to be at the CAS's address with the same read ordering. Between that load and the
loop there is a chain of single-predecessor blocks, and nothing in that chain may write
memory or have a side effect. That covers ordered atomics (non-unordered loads count as
writes in LLVM), fences, calls that may write, and volatile accesses. Other header phis in
P's chain must take nothing from outside the loop.

How the first value of P could escape, and what stops it:
- Another use of the load (a later test, a select, a store to memory, a call argument, a
  phi in another block before the loop): `hasOneUse` fails. Checked with
  `$G/v8sel.c` (a `first` flag, unmarked, bug found).
- A second header phi that takes P on the backedge (`prev = cur`): the walk over P's
  in-loop phis reaches P's entry edge again and rejects the loop. `$G/v7prev.c` gives
  buggy 1 (at -O1 LLVM folds `prev` into P, so the stored value is the same).
- An effect between the load and the loop: a noinline call that stores a flag another
  thread waits for (`$G/v1call.c`): t's CAS loop is not marked (the 1 mark is u's spin),
  `[BUG] Abort`. A plain store (`$G/v4store.c`): not marked.
- An effect inside the loop before the CAS (`$G/v6inloop.c`, a release store of `ready`
  each iteration): the loop is marked, but the runtime does not block an iteration that
  has an effect. The bug is found (buggy 1).
- Treiber push with `n->next = old` in the loop (`$G/v5treiber.c`): not marked, bug found.
- Reload-after-fail form (`$G/reload.c`, `seen = x; cur = seen; loop { CAS(x, cur, ..);
  cur = x; } if (cur != seen)`). Here P is related as REL_LOAD under the strict rule, so
  `casRetryEntryOK` does not guard it. It is still not marked at -O0/-O1/-O2, because the
  carried-load rule rejects a load-carrying phi that the CAS uses. The bug is found.
  `-x100` gives 47 buggy.
- Plain (non-atomic) loads between the load and the loop are allowed. They see nothing
  the equivalent run (the initial load reading the newer write) cannot see without a
  data race. Any such difference would itself be a race that C11Tester reports, so I
  found no verdict change.

Path argument: each block in the chain has one predecessor, so the path from the load to
the loop is unique and fully scanned. Instructions above the load do not matter, because
the newer write can still be read by the load (no hb from them to that write through the
load).

## Other effects

- `test/regress/run.sh` with `CDSPASS=wt-fix5-pass/build/libCDSPass.so` (under ulimit):
  423 passed, 1 failed. The failure was randomized execution-timed-lock-prompt.c (`-x 30`), a 2.5 s
  wall-clock test. It passed when run alone, twice with the new plugin and twice with the
  old one, so it is timing noise from the parallel load, not the pass.
- Instrumented IR at -O1, new plugin against lib-next (ae44793), for the GenMC corpus tests
  the README names (mpmc-queue, linuxrwlocks, spin-cas1-8, spin-cas-res*,
  spin-cas-onebranch, weak-cas-loop, big0 variants): identical for every variant. So the
  reductions on those tests are kept.
