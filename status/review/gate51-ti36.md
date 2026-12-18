# Gate 51: TI-36 / TI-37, branch ti36 (0dc47c2..743d075: 0dd3551, c40406f, 743d075)

Verdict: **pass, no majors.**  The TI-36 shortcut does what the parked read would have done if
it had not been collected.  The TI-37 hasLocation change agrees with eager adoption on every
window program I tried.  The condvar destroy change is correct but makes memory grow about 8x
faster in programs that create many condition variables (a minor, quantified below).

Reproducers and logs: logs/gate51/.  Base for comparisons: a build of 0dc47c2 from
`git archive` in my scratch dir.  lib-next moved to c48f5be (the park merge) while this gate
was running, so it was not used as the base.

## Runs (wt-ti36 libmodel.so as built at 743d075, CDSPASS=lib-next/libCDSPass.so)
- test/regress/run.sh in full (4 shards): 439+470+405+386 = **1700 passed, 0 failed**.
- test/hybrid/fork-replay.sh: **56 passed, 0 failed**, 0 skipped.
- test/trust/window-scripts.sh: **53 passed, 0 failed**.
- Identity against 0dc47c2.  On 20 programs (14 drawn at random from the gate-45 list, plus
  6 rwlock/cond regress tests including the new rwlock-m-timed-await.c), each in three modes:
  `-g -v1 -M genmc` counts, `--seed 3 -x 20 --trace-hash`, and
  `--seed 5 -x 20 --trace-hash -m 2 -f 1`.  Result: 57 SAME, 3 EMPTY (memcpy-multiple-members1.c
  prints nothing on either library), 0 DIFF.  logs/gate51/identity.out.

## 1. TI-36: a freed region read ends the wait.  Sound; no major.
Code reading:
- **When it applies.** collectActions returns early under trust_mode, so only randomized execution with
  -m (or a window's randomized execution prefix) can set the flag.
- **Equivalence with the old check.** A read is removed only when its rf write is
  READY_FREE.  Being freed means a write is mo-before another write (it is reached through
  the in-edges of a kept write); this also holds with -r.  So the read was not mo_last, and the
  pre-collection await_may_end would have returned true for it.  The shortcut gives the same
  answer as if the read were still in action_trace.
- **Clearing and rollback.** The flag is never cleared.  It is compared against block_start,
  and every randomized execution AWAIT site re-marks the region (cds_block_region) at the start of each
  iteration: rwlock rd/wr, barrier, once, guard, pipe, poll/select, epoll.  So an old value
  is below the new start, and one grant cannot turn into a permanent "may end".  Thread
  objects live on the snapshotting user heap (Thread_malloc), so the field rolls back with the
  execution.  Forked windows and sessions copy it with the process.
- **False bugs.** A grant only re-runs the loop, whose reads take the latest write
  (PrimLatest), so it cannot cause a false bug.

Empirical check: 30 seeds x 300 executions per configuration (logs/gate51/seeds.out), on
programs that use AWAIT heavily.

| program | none | -m 1 -f 1 | -m 2 -f 1 |
|---|---|---|---|
| rwheavy.c (2 readers, 2 writers, timed and blocking, 4 iterations) | 9000 ok | 9000 ok | 9000 ok |
| rwdead.c (writer never unlocks; readers block) | 9000 deadlock | 9000 deadlock | 9000 deadlock |
| barrier.c (3 threads x 40 barrier waits) | 9000 ok | 9000 ok | 9000 ok |
| bardead.c (one thread misses a barrier round) | 9000 deadlock | 9000 deadlock | 9000 deadlock |
| once.c, seqlock.c, spinflag.c (user spin loops) | 9000 ok | 9000 ok | 9000 ok |
| rw-recur.c (the TI-36 trigger) | 9000 ok | 9000 ok (base 0dc47c2: 60 false deadlocks) | 9000 ok (base: 63) |

No run was killed and no run was slower than about 1.3x without -m.  A real deadlock is still
reported in every execution under -m: no lost deadlocks and no livelock.

Minors:
- m1. The shortcut skips await_may_end's "superseded by the thread's own later write" rule.
  A freed read of a location the thread writes later in the same iteration now ends the wait,
  where before it was skipped.  This is harmless today because no randomized execution AWAIT loop reads and
  then writes the same word in one iteration.  To be exact, region_read_collected could store
  the location, and await_may_end could check it against `written`.
- m2. doc/genmc-mode.md §4.5 (around line 635) and the await_may_end comment do not mention
  that a read removed by -m counts as "not the end of mo".

## 2. TI-37: hasLocation counts lazy, not-yet-made prefix locations.  OK.
- **Callers.** The only caller is pthread_rwlock_init (pthread.cc:1163), and it calls it only
  under trust_mode.  Without a lazy adoption (`!lazy || !adopted`) the result is unchanged.
- **Forgotten locations.** A group that is already made falls back to the table.
  forgetLocation touches the group (touchLoc) before clearing the lcid, so a location the
  window forgot stays forgotten.  pGroup holds only locations that had prefix events, which
  eager adoption would have bound too.  So init never stores to a location that eager
  adoption would not also store to.
- **Eager vs lazy.** I ran `C11TESTER_ADOPT=eager` against the default (lazy) and compared the
  window and TruSt summary lines.  Programs: test/trust/window{,-park,-fd,-threads}/*,
  test/regress/window-*.c, logs/ti36/re{,2}/*.c and rw-recur.c (85 programs).  Settings:
  seeds 2 and 3, `--window 4/10/20/40/80`, with and without `-m 1 -f 1`.
  Result: **1601 SAME and 13 DIFF; neither kind of DIFF comes from adoption.**  8 DIFFs are
  window-fd-peer.c, where only a pid in the "never opened" refusal message differs.  5 are
  window-nondet.c, which is nondeterministic on purpose: its replay mismatches change from run
  to run.  Coverage gaps: window-chain-cut.c, window-collect.c, window-psc-cap.c and
  window-psc-cap-under.c went past the 60 s per-run limit in both modes, so I stopped them
  after 3 configurations each.  window-lazy-forgot.c is a SHLIB test that run.sh covers.
  (logs/gate51/ea.out; script logs/gate51/ea.sh)

## 3. pthread_cond_destroy keeps the object when step_names is set.  Correct; one minor.
- **Freeing.** The object is SNAPSHOTALLOC, so it goes away with the snapshot rollback at the
  end of each execution, and with the process for forked window executions and session states.
- **Fork vs replay.** step_names is set in both: by window_init for any window, including
  --window-replay, and by controller init for --record and --replay.  fork-replay.sh 56/0 and
  window-scripts.sh 53/0.
- **Scripts without a window vs plain randomized execution.** `--seed 3 -x 30 --trace-hash` with and
  without `--record` gives identical hashes on cond-reinit.c, window-cond-reinit.c and
  cvloop.c, with and without -m 2 -f 1.  cond-noreinit.c differs under -m 2 with --record,
  but 0dc47c2 differs in the same way: this predates the diff (with step_names set, the chain
  cut changes what -m collects).
- **m3 (memory).** Each destroyed condition variable now keeps a fresh address alive, so each
  one adds new per-location model state.  This costs about 1.5-1.7 KB per cond
  init/destroy, against about 0.16-0.2 KB on 0dc47c2, which already grows linearly.
  -m does not reclaim it.  logs/gate51/cvstack.c (one stack condvar init/broadcast/destroy per
  iteration), `-x 1 --record r.scr`, max RSS new vs base:

  | iterations | new | base |
  |---|---|---|
  | 3e5 | 625 MB | 165 MB |
  | 1e6 | 1.98 GB | 0.49 GB |
  | 3e6 | 5.9 GB | 1.4 GB |

  With `-m 100 -f 10 --record` at 1e6: 1.73 GB vs 0.24 GB.  With `--window 3000000` at 1e6:
  1.98 GB vs 0.49 GB.  Under the 8 GB ulimit, about 4.5M condvar lifetimes in one execution
  would run out of memory.  This matters for long session/window runs of C++ code that makes
  a std::condition_variable per object (futures, per-request state).  Possible fix: queue the
  kept objects and delete them once step_names->prune passes the chain's last action
  (oldest_kept_seq), or once a window can no longer adopt them.

## Constraints
- c1. The TI-36 flag depends on when -m collection runs, so a randomized execution and its replay
  can grant a prim AWAIT at different points.  Scripts cover this through stepAhead, and the
  author's oracle with `-m 1 -f 1 --fork-replay` was clean.  A new AWAIT site must re-mark its
  block region every iteration, or the flag will end every later wait in that region.
- c2. Keeping the condvar objects relies on step_names being set wherever a window or script
  can name actions.  A future path that adopts prefix chains without step_names would
  reintroduce TI-37's condvar case.
