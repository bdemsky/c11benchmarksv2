# Gate review: CDSPass fix4-pass (ccb4654..ae44793)

Commits: b03e8b4 (local read after the loop), 2e18687 (carriedPhis: no use after the loop
when there is a second exit), ad6d75d (volatile non-zero address-space accesses count as
left native), ae44793 (README).

## Result: 0 major, 0 minor

No significant problems found.

## What was checked

- Plugin build is current: wt-fix4-pass/build/libCDSPass.so (01:56:22) is newer than
  CDSPass.cpp (01:56:19); the later commit ae44793 touches only the README.
- Runtime regress suite (wt-next, CDSPASS=fix4 plugin): `regress: 418 passed, 0 failed`.
- The branch's pass-* tests (wt-fix4-pass/test/regress/pass-*.c*, incl. the two new ones)
  run through wt-next's run.sh: `regress: 73 passed, 0 failed`.
- pass-addrspace-volatile-loop.ll by hand (opt-21 ... | awk): prints only `@mix`, as the
  header says.
- Soundness reasoning on the new rules:
  - carriedPhis: any value carried across iterations must go through a header phi, and any
    copy of it kept for later is an in-loop use (rejected).  With a header-only exit, a
    value used after the loop is the exiting (unblocked) iteration's, so allowing after-loop
    uses there is sound; with another exit, all after-loop uses are now rejected
    (conservative).  getExitingBlocks covers exits from subloops.  A header that does not
    exit gives headerTestCone 0, so carried phis are rejected.
  - localStoreHarmless: any load of the local outside the loop now rejects, which also
    covers a local read before the loop in an enclosing loop's next iteration.
  - atomicLeftNative: only adds loops to the unmarked set; no new instrumentation.

## Reproducers run (all behave correctly)

Script: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate4pass/run1.sh (compiles like run.sh at -O1 with the plugin, runs C11TESTER=-g,
then GenMC with compare.py's flags), all under ulimit -v 8000000 and timeout -s KILL 120.

- /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate4pass/a.c: header test on a carried r plus a second exit (break on z), r not used after the
  loop.  Still marked (1 cds_spin_enter).  c11tester -g: 5 complete, 3 blocked, 0 buggy;
  GenMC: 3 complete, 5 blocked, no error (count difference is the documented spin-load
  header-test difference; verdicts agree).
- /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate4pass/b.c: header-only exit, carried r used after the loop (`while ((r&1)==0) r=x;
  assert(r!=3)`).  Still marked; c11tester -g finds the assertion (1 buggy, 2 blocked);
  GenMC reports the same assertion violation.
- /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate4pass/c.c (pass-carried-second-exit.c at -O0): 0 spin marks; `-g -b 80` gives INCOMPLETE,
  as expected.

## Triage (coordinator, 2026-12-10)
No findings. Regress 418/418 with the fix4-pass plugin. Corpus rerun: no new DIFF; the new
timeouts (big0, lastzero N=15, barrier5, hwqueue-ra, par_length N=600, coarse-set) are the 60 s
compare.py default under load: big00 takes ~78 s on every runtime build back to wt-review4,
with either plugin. Merged: llvm21 fast-forwarded to ae44793, pushed; lib-next plugin updated.
