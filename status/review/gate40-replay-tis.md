# Gate 40: replay-tis (TI-27, TI-28, TI-30)

Diff: `git diff 603cef6..replay-tis` (ca6a873 TI-27, c553adc TI-28, 8459d97 TI-30).
I reviewed it on clean `git archive` copies of both commits, built in
`benchmarks/logs/gate40/{src,base}`. wt-replay2's own libmodel.so is older than
snapshot.cc, so I did not use it. Reproducers are in `benchmarks/logs/gate40/repro/`.

**Verdict: not ready.** I found three majors: two in TI-27, one in TI-28. TI-30 looks sound.

## Suites (src = replay-tis)
- run.sh (4 shards, CDSPASS=lib-next): 348+334+368+365 = **1415 passed, 0 failed**.
- fork-replay.sh **45/0**, window-scripts.sh **9/0**, scene-store.py **ok**, store-verdicts.py **ok**.
- Benchmarks in c11bench, base vs src, same seed:
  - RocksDB `inlineskiplist_test InlineSkipTest.ConcurrentInsert1 -x100`: 100/100 complete on both, same output.
  - Halide `lost_wakeup100 -x1`: complete on both, same output.
  - Halide `keep_awake_small -x2`: 2 complete on both, 49 s vs 50 s.
- Determinism spot check, base vs src: `-g` counts were identical on msqueue-bug, symmem, rwlock-readers, arena-place-growth, twophase (682/1 buggy) and points. msqueue and names-pool hit the 120 s cap on both. The digests of the fixed-seed `-x30` output were identical for every program, but the grep caught little output, so this check is weak. The author's 15-program byte-identity check stands as the main evidence.

## Majors

### M1 (TI-27): the dropped SC edges leave the execution "certified", so a window opens on a prefix randomized execution's S cannot linearize and reports no completions
`scFreeWrite` turns off the last-SC-write edge and the SC-fence edges. It does not
count `scorder->relaxed`. A read that used to be refused, because of the fr edge
the dropped edge implied, is now accepted without relaxation. So `sc_certified()`
stays true while the execution order is not a psc linearization. That is the
invariant both `--validate-sc` and window adoption (`adoptFinish`) rely on.

Reproducer: `repro/cert2.c`. T1 stores x=1 (seq_cst), T2 stores x=2, T3 does `xchg(x,3)`, then main loads x.
```
C11TESTER="-g --record h%d.scr" ./cert2                 # 6 complete
C11TESTER="--replay h3.scr --validate-sc" ./cert2
  src:  0 uncertified, 1 not linearizable in execution order   (validator invariant broken)
  base: 1 uncertified
C11TESTER="--replay h3.scr --window 19" ./cert2
  base: window refused (prefix not a psc linearization)
  src:  window opens after step 19 ... 1 window execution (complete 0, blocked 0,
        pruned 1, buggy 0); "exhaustive modulo prefix-first order"
```
-g's own h3 continues: main reads 3 and the run completes. The window says this
prefix has no consistent completion, and calls that exhaustive. That is a wrong
verdict, and it would hide any bug after the cut. `cert.c` with `g2.scr` shows the
same validator failure without the main load.

Fix: when `sc_script_free_write()` actually suppresses an edge (a non-NULL
`last_seq_cst`, or a skipped fence edge), add to `scorder->relaxed`. A simpler
option is to make every `scFreeWrite` execution uncertified.

### M2 (TI-27): the fix never applies in sessions, so a session `replay` of the TI-27 test's own script still diverges
`session.cc set_cursor()`, and `trace_script()`, clear `s->genmc = false` and
`s->window = -1` on every cursor script. `scFreeWrite()` needs `genmc`, or
`window >= 0`, so it is always false in a session. This affects `replay` of a
`mode genmc` script, `continue K` and `pick` of window executions, and restore
by replay. A state's own script, `sN.scr`, is also written as `mode random` +
`sc-free`, so a later replay of it gets no relaxation either.

Reproducer: `repro/ti27-session.session` (`replay scro-g14.scr`), with
`script-g-sc-rmw-order.c`'s `-g --record scro-g%d.scr`:
```
--replay scro-g14.scr            -> trace hash matches          (CLI: fixed)
session: replay scro-g14.scr     -> "diverged at step 18 (line 28): the write it names
                                    cannot be read here ... [3.7] rmw-read" ,"outcome":"diverged"
```
It behaves the same with `--window-replay`, and with a trimmed script (cursor
mid-execution) followed by `window`. This is the TI-28 commit's "replay of a
window's buggy execution" path, which the agent sessions use. Fix M1 before you
extend the relaxation to sessions: once windows open on such prefixes, M1 starts
to bite.

### M3 (TI-28 part 2): `run_until bug` (or `step`) after a diverged move hides the bug it found: outcome "diverged", no "bug"
`new_state()` reads `get_choice_state()->diverged`. After a move whose replay
diverged, the cursor goes on in place, and the flag stays set. Only
`followFrom`/`keep_resumed` clear it. A later `run_until`/`step` that ends the
execution is labelled "diverged" and `first_bug` is skipped. That run's end is
real, because it is the run_until's own random run, not a script's end.

Reproducer: `repro/dv.c`, `repro/bad.scr`, `repro/ti28-rununtil.session`
(`replay bad.scr; run_until bug; state`):
```
base: run_until -> "reached":true,"outcome":"buggy","bug":"Program has hit assertion in file dv.c at line 12"
src:  run_until -> "reached":true,"outcome":"diverged"        (no bug; state agrees)
```
Fix: mark the divergence on the state that the diverging move created. For
example, use the controller's divergence for the current command only: clear
`st->diverged` when a command starts a new run from a reached state, or have
new_state test "this command's replay diverged" instead of the flag.

## Minors
- m1 (TI-30): MREMAP is now in place only, and zone mappings are contiguous, so
  growing a large chunk is effectively always malloc+copy+free. Peak address space
  is old+new. With `ulimit -v 3000000`, `big.c` (2 threads x 3M RMWs) is cut off
  as too long at 1,572,864 actions, against 1,610,752 for base (-2.4%). With
  8 GB it completes on both (17.8 s vs 19.3 s).
- m2 (TI-30): holes from freed direct-mmapped chunks are never reused, because the
  bump pointer only grows. The zone is 23 TB and resets each execution (fork), so
  this is harmless, but nothing documents it.
- m3 (TI-30): growing the zone's last mapping in place does not advance
  `heap_zone_next`. The next map then hits EEXIST and skips to a 1 GB boundary.
  That is correct, but wasteful and easy to misread.
- m4 (TI-28): `cursor_fields`/`until_reply` drop the race message too (`!div`).
  That is consistent with M3's intent, but it shares M3's bug.
- m5 (TI-27 doc): scripts.md says write relaxation applies to "a `-g` script's,
  a window script's after its `window` line" steps. It does not apply in sessions
  (M2); the doc should say so, or the code should change.

## Constraints / checked, no finding
- TI-27 scope: `curStep()` is NULL once `st->following` is 0, so the relaxation
  does not reach the `end random` tail or plain randomized execution. `sc_c11_off` is saved and
  restored in `w_modification_order`, which has no early return. It is also a
  snapshotted member, so a longjmp/rollback cannot leak it into later executions.
  The relaxation only removes edges that S=execution order would add. Reads stay
  under `readOK`, so coherence itself is not weakened. The problem is only the
  certification (M1).
- TI-28 part 1: a sleep-set ATOMIC_WAIT exists only when the script's own
  CK_SPURIOUS_WAKEUP choice made it, and spurious wakeups are legal at any time.
  `wantedSleeper` returns -1 when not following, so randomized execution is unchanged. It
  creates no false wakeup.
- TI-28 downstream: python/c11t and schema.json have no outcome enum. storage.py
  compares outcomes as strings (`_end_match`), so "diverged" yields an honest
  mismatch message. `outcome_index` is used only for randomized execution counts, which never see
  "diverged".
- TI-30 address map:
  - The zone 0x680000000000..0x7f0000000000 sits above the shared heap
    (0x600000000000 + at most 4 TB via C11TESTER_HEAP_MB) and above the
    0x500000000000 strtab bump and the 0x10/0x11/0x12/0x13xxxxxxxxxx zones. It is
    below the 47-bit limit and below mmap_base, even with 1 TB of ASLR offset.
  - The lib and model zones are unaffected: the heap left the model zone.
  - The shared mspace has mmap disabled, so it never uses the zone, and no
    cross-process bump divergence can alias shared memory.
  - Kept-state and forked processes each continue their own snapshot's pointer.
  - Program MAP_FIXED into the zone would clobber it. That is pre-existing for the
    0x6000 heap, and ASan/MSan layouts are irrelevant (not supported).
- `--random-mem` and session heap sizing are unchanged; the first segment is just placed elsewhere.
