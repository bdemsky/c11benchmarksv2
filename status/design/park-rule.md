# Park rule (v3 §2.4, step 14): plan

Branch `park` (wt-park, from next ab0e17f).  GenMC (GenMCDriver.cpp
1549, 2520-2548, 2793; Scheduler.cpp 186-220; SAVER filter 1032): a lock
read whose maximal rf blocks is not added, the thread waits for the next
write to the address; when nothing else runs a parked read is added for
real (it reads the maximal write and blocks: a true deadlock graph, with
its non-blocking alternatives); candidates that block are dropped except
the maximal one; a backward revisit that gives a lock read a blocking
value removes the read and parks the thread.

**Primitives.**  (1) mutex `lock` (normal, error-checking; a recursive
relock makes no action), (2) `sem_wait` (a counting mutex, same action
and probe in `process_sem`), (3) the futex queue's tentative-entry
probes (join, wake, move, add, a woken waiter's resolve: they wait for
another waiter's confirm or leave) as a separate commit, kept only if it
pays.  Unchanged: trylock, timedlock and `sem_timedwait`/`sem_trywait`
(they poll trylock: observe, never probe); condition variables (a waiter
sleeps; resolve candidates are already filtered; no probe); FUTEX_WAIT's
own park (no event); barrier, rwlock, once, guard, join, spin-assume
(AWAIT, as GenMC's runtime headers with BAM and IPR off).

**Parking and waking (TruSt order).**  `selectThread` skips a thread
whose pending op would block by the tables (mutex `locked`, sem `count
== 0`; for the queue, the chain end's state has another thread's
tentative entry) unless it is replaying a recorded event (a recorded
probe or lock read: the graph says it runs) or holds a one-shot grant.
No scheduler sleep and no wake list: the predicate is re-evaluated at
each step, so the thread becomes runnable right after the chain write
that frees it (an unlock, a post, a confirm/leave), as GenMC's
`checkReconsiderReadOpts`.  If nothing can run (best == NULL, not
replaying, not a window finish), before the timeout search, the parked
thread with the smallest ctid gets the grant and runs its op as today:
candidates are filtered, so it reads the chain end (a probe: the true
block, deadlock check unchanged) or a stale non-blocking write (ghost).
Placing it before timeouts keeps today's state at that point (a probe
already exists), so `resumable_timeout` and the repeated-timeout rule see
the same thing.

**Candidates.**  For a new chain read of a parkable op (curNew only, not
replays), `chain_read` drops candidates whose state blocks the op, except
the chain end (GenMC's SAVER).  So no stale-held READALT, no junk probe.

**Revisits.**  `calcRevisits` (during the execution, where the write's
state and cvState are available) marks a TW_BACKREV item `drop` when the
read is a parkable chain read and the write's state blocks it (a lock's
write part, count 0, a tentative entry).  `applyBackRev` then leaves that
read out of the new graph (it is its thread's last event there); the
replay skips the thread (no recorded event), and after the replay it is
parked by the tables (the revisiting write holds the mutex) until the
next freeing write, when it reads anew (with its alternatives).  The
revisit itself is still needed (it gives the other lock orders).  The
maximality check is unchanged.

**Windows and sessions.**  A thread randomized execution disabled on a mutex/sem is
still woken at the window's start (`wake_parked`) and is then parked by
the rule until a window write frees the mutex; if nothing frees it, it
probes at the end (blocked, or deadlock), as today when the probe reads
the end.  Finish (`finish=run`): unchanged (waits per randomized execution, no probe).
Stops/idle threads: never granted; a thread parked on a stopped thread's
mutex probes at the end (blocked/stalled as today).  Scripts: `probe`
steps remain (end probes only); `-g` and randomized execution replay them as today;
scripts recorded by an older libmodel may name a stale probe the new
`-g` will not offer (a divergence report; tests re-record).  Session
`choices` are randomized execution's (locks already disabled): unchanged.  `explain`,
`state`: a parked thread shows as runnable until it probes (as today
before its probe).

**`-m`.**  No change expected: a parked thread is a thread about to lock
(its future candidates start at its hb bound, which the chain cut
already respects); fewer probes means fewer chain_rf pins.  Checked by
the window-oracle `-m` runs and `fzm` hashes.

**Outputs.**  `-g` "blocked executions" lower (stale probes gone; the
two-thread lock/unlock check: 2 complete, 0 blocked, as GenMC);
"pruned" may rise (the re-issued read's stale-free alternatives are
ghosts, as GenMC's), complete/buggy unchanged.  Window `explore` blocked
counts and the `blocked` outcome groups fall (saved results compare as
"tool changed", not "changed").  Regress EXPECT lines with blocked counts
(about 18 files, e.g. session-prim-event.c, prim-event-replay.c's
numbered scripts) are updated with the reason.  Randomized execution: untouched
(trust-mode only); hashes checked.  prim-compare.py compares blocked
counts exactly: I will add a tolerance (blocked <=, pruned free) or run
it against a pre-park build of this branch.  A `--no-park` switch for
one release so the comparison can run in one binary? (proposal; cheap).

**Acceptance.**  gc.sh-style compare (pre-park build of ab0e17f vs park,
same binaries, plus wall time) on the corpus + regress -g list; the
oracles (prim, window --park/--fork-replay/--threads/--fd); run.sh,
fork-replay.sh, window-scripts.sh, test/hybrid suites.
