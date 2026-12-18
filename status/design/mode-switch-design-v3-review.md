# Review of mode-switch-design-v3.md

Reviewer: independent read of v3 against `wt-next` (HEAD 6c88472),
`doc/genmc-mode.md`, v2 and the audit.  Read-only; two small experiments
(below).  Scope: major issues only.

**Verdict: 2 major issues.**  The mutex design (chain + probe + ghost) is
sound in principle.  It does reproduce today's events: I checked the
2-thread lock/unlock case, and `-g -v3` today gives 2 complete, 2 blocked
and 1 pruned, as §2.4 says.  The switch, the clocks, the PRNG and the
fork-vs-replay plan are coherent.  The two majors are (1) the condvar
"pick" mechanism, which as specified loses wakeups; and (2) the step-3
acceptance oracle, which cannot hold for the prefixes the step is meant to
test.

---

## M1. A pick alternative never revisits, so a waiter whose resolve/probe precedes the notify can never be woken (condvar, futex and semaphore lose executions)

**What v3 says.**  §2.7: a non-default pick is a `TW_PICK` work item.  It
"cuts the graph to that event and sets `aux`", and it works "the
`TW_WEAKFAIL` mechanism".  §3.3: an untimed waiter that is still waiting
gets a resolve, which is a probe.  The probe is graph-blocked and is woken
only by a backward revisit from a later chain write.

**Why it fails.**  The two cases differ:
* `TW_WEAKFAIL` changes a *read* that writes nothing.  Nothing needs
  revisiting.
* A pick changes the *value of a write*: which waiter the notify removes.

In the driver, `calcRevisits` runs only for a new write
(`trust.cc:687`, `curNew && ...`).  `applyWeakFail` cuts the graph and
replays it (`trust.cc:2041-2049`), so the notify's write is replayed, not
new, and no revisit is computed for the alternative value.  The only
revisits of earlier reads by the notify are those computed for the default
pick.

**Scenario.**  This is the "two waiters, one notify" litmus of step 10.
The file is `scratchpad/design3-review/cv3.c`:

```c
W1: lock(m); waiting++; cond_wait(c,m); woke1=1; unlock(m);
W2: lock(m); waiting++; cond_wait(c,m); woke2=1; assert(woke1); unlock(m);
N : lock(m); if (waiting==2) cond_signal(c); unlock(m);
```

Under next_P (W1 has ctid 2, W2 ctid 3, N ctid 4), the events run in this
order:
1. W1: J1 (join), release, then its resolve.  W1 is still waiting, so the
   resolve is probe P1, which reads J1 and graph-blocks W1.
2. W2: J2 (join), release, then probe P2, which reads J2.
3. N: reads J2 (waiters {W1, W2}).  The default pick is the smallest join
   stamp, so N picks W1.

Work items pushed:
* Revisit P1 by N: W1 resolves.
* Revisit P2 by N: W2 reads "still waiting" and stays blocked.
* `TW_PICK(W2)`: cut at N, set aux to W2, replay.  P1 and P2 are kept and
  still read J1 and J2.  N is not new, so it pushes no revisit, and both
  waiters stay blocked.

No graph contains "N picks W2 and W2 resolves", so `woke2 && !woke1` is
never reached.  Today's word encoding finds it: `C11TESTER=-g ./cv3` hits
the assertion, with 0 complete, 2 blocked and 1 buggy executions.

The same loss hits:
* `FUTEX_WAKE(n)`, which runs `cond_signal` inside `wq_wake`;
* `sem_post`, through the same waitq;
* any notify that follows a waiter's probe in a replayed graph.

The step-11 test ("`FUTEX_WAKE(1)` with two waiters") depends on exactly
this.

**The obvious workaround hits a second problem.**  One could run a waiter's
resolve lazily (only when nothing else can run), so that the notify comes
first and its picks are explored forward.  Then the resolve's forced rf
breaks `maximalExtension`.  Here is a scenario:
1. The notifier N (ctid 2) is in a `usleep` while W (ctid 3) joins (J_W).
   N's sleep then times out.
2. N signals (write N1, which picks W).
3. N continues before W, because its ctid is smaller.  It does
   `cond_timedwait(c)`, which writes J_N.
4. W's resolve now reads N1, its only allowed candidate, but J_N is the
   latest chain write.
5. A later write (for example to a `y` that W read before its lock)
   backward-revisits a read that comes before all this.  That deletes the
   resolve, and `maximalExtension` (`trust.cc:1886-1930`) expects J_N.  It
   refuses the revisit with `failMonotone` set.

The forward regeneration after that revisit makes the same schedule, so no
variant passes, and every graph in which W reads `y=1` is lost.  §3.3
Rk(ii) says only that a forced resolve rf "loses, not invents"; it does
not notice that the loss reaches unrelated revisits.

**Fix (any one, before step 10):**
* (a) Treat the notify's write in a `TW_PICK` replay as new: run
  `calcRevisits` for it, with the probes as candidates.  Keep resolves
  eager, and argue that there are no duplicates: graphs that differ in
  `aux` are distinct.
* (b) Make "picked" part of the chain state, so a waiter moves from
  *waiting* to *signalled*.  The resolve then becomes an ordinary chain RMW
  that removes the waiter from *signalled* and reads the chain end.  This
  removes the forced-rf read and its special case in `maximalExtension`.
  The pick still needs (a).
* (c) Make the victim the waiter's choice: it consumes the signal by an
  RMW, so the victim is found by RMW-order exploration, with no `TW_PICK`.
  That needs a careful definition of eligibility.

Whichever is chosen, add a litmus test where both waiters probe before the
notify.  The outcome-set test of step 10 would catch the loss only if its
"two waiters, one notify" case has that shape and distinguishes which
waiter woke.

## M2. The step-3 oracle (ii) cannot hold when the prefix has a failed spin iteration or a parked `AWAIT`

**What v3 says.**  Step 3 brings in unified spin records, `AWAIT` for
spin-assume, and the "enable every `AWAIT` once at the window start" rule
(§5.1.3).  Its oracle (ii) says: complete window executions = full `-g`
executions whose first N events (thread, index, rf) equal the prefix.

**Why it fails.**  In `-g` a spin iteration with no effective write ends in
`cds_assume(0)` (`cmodelint.cc:409`, `433`).  A `-g` graph therefore never
contains a failed spin iteration followed by more events of that thread:
the failing read is revisited instead.

In randomized execution, under v3, the same loop parks in `AWAIT` after the failed
iteration and later runs another iteration.  Two cases follow:
* **Thread parked at the cut.**  Its prefix ends with the failed
  iteration.  Every full `-g` execution with that prefix has the thread
  blocked forever.  The window, by design, re-reads and completes.  So the
  window has complete executions that the filtered `-g` set lacks.
* **Spinner that got through before the cut.**  The prefix holds the
  failed iteration and then the successful one.  No `-g` execution has
  that per-thread event sequence, so the filtered set is empty.

**Scenario.**  A message-passing program where the reader spins on `flag`
and randomized runs the reader once before the writer.  Any cut after that
point breaks (ii).

**Effect.**  Either the oracle fails on a correct implementation, or it is
quietly limited to prefixes without spins.  In the second case the step's
two new risks (spin-record unification and the `AWAIT` re-read at the cut)
go unchecked.

**Fix.**
* Build oracle prefixes that have the `-g` shape: script the random tester to
  follow the first N events of a chosen `-g` execution.
* Add a separate check for the re-read.  For a prefix whose last event in
  thread T is a failed iteration, the window's complete executions should
  equal the `-g` executions that match the prefix *with that iteration
  removed*.

The same caveat holds for (ii) once the S-cut lands in step 5, since §5.3
knowingly drops executions.  State that (ii) applies only to programs
without SC, or run it before the cut.

---

## Checked and found sound (no major)

* **Mutex chain = lock word.**
  * The chain is totally ordered.
  * The candidate rule (`prim_candidates`) matches `build_may_read_from`
    plus `r_modification_order` on the word.
  * The ghost reuses today's atomicity-violation flow (§4.4 of
    genmc-mode.md), and the ghost's revisit gives the other order.
  * The I1 replay argument in §2.5 holds, because releases are po-after
    their lock and every chain successor of a write is an RMW.
  * The count oracle in step 8 measures parity directly.
* **Prefix adoption.**
  * Prefix reads cannot be revisited, and `calcRevisits` stops at them.
  * A window ghost that would need to revisit a prefix RMW is correctly
    refused, because that order contradicts the prefix.
  * The `AWAIT` re-read loses nothing: the re-read may take any candidate.
* **Futex/semaphore over waitq.**
  * Making the value check a model load is correct.  If the waker's
    critical section comes first, hb through q.m forces the new value; if
    it comes later, the waiter is already counted.
  * The semaphore store-buffering argument (a porf cycle) holds.
* **Fork vs replay.**  Using replay as the oracle for the fork in step 6 is
  the right check.

## Smaller points (not majors; fix while implementing)

1. **§2.3 is missing a case.**  An *enabled* lock can read a stale "held"
   write.  Today this is the ReadAlt of a failed CAS, and it is one of the
   two blocked graphs in the 2-thread count.  It must become a blocked
   probe at that index, but it is neither "observes" nor "would change
   state" as §2.3 words them.
2. **Replay of a probe or a resolve.**  The replay branch of `selectThread`
   skips a thread whose pending action is disabled or whose thread is
   asleep (`trust.cc:428-431`).  A recorded probe (pending lock disabled)
   or a resolve (waiter asleep) would end in "replay cannot make progress"
   unless that is special-cased.
3. **Memory order of chain events.**
   * Randomized execution tags `ATOMIC_LOCK/UNLOCK` as `seq_cst` (`mutex.cc`).  If the
     chain events inherit that, `scEvents` becomes > 0 for every mutex
     program (`trust.cc:640`), so the lazy-SC cost is paid.
   * They would also forbid an SB pattern with two trylocks that the
     acq/rel word allows.  C++ allows it: a failed `try_lock` has no
     synchronization and may fail spuriously.
   * Specify acq/rel, as `TRUST_ACQ/REL` are today.
4. **Repeated-timeout rule.**
   * `iterationEffective` compares values per location (`TWin`), not
     counts.  §2.7's "effective-write counters" would make every
     lock/unlock or join/leave iteration count as an effect, so timed
     condvar and semaphore retry loops would never block in `-g`.
   * Chain writes need comparable values: held/free, and the waiter set.
5. **The trace hash includes values.**  Pointer values differ between
   processes under ASLR.  Step 1's "same seed twice → same hash" therefore
   needs the `ADDR_NO_RANDOMIZE` re-exec in step 1 itself, or it must hash
   pointer values by class.
6. **The S-cut (§5.3) is a known loss, but nothing reports it at run
   time.**  Example: prefix `x.store(1,sc)` by T1; in the window T2's
   `x.load(sc)` can never read 0.  Window `outcomes` should say that it
   is exhaustive "modulo prefix-first S".
7. **POSIX.**  XBD 4.12 lists `pthread_cond_signal/broadcast/wait` among
   the functions that synchronize memory.  Dropping the notify-to-waiter
   hb edge (§3.3) conforms to C++, but it may report races in POSIX code
   that relies on it.  Randomized execution already does this, so it is not a
   regression, but it should be documented.
8. **Seeds for continuations.**  `mix(S, w, k)` is one seed.  Several randomized execution
   runs from the same continuation need a run index in the mix.

## Experiments

Scratch directory: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/design3-review/`.

* `m2.c`, 2 threads doing lock/unlock, under `-g -v3`: 2 complete,
  2 blocked, 1 pruned (matches §2.4).
* `cv3.c`, two waiters and one conditional signal:
  * `-g` (word encoding) hits `assert(woke1)` in W2, with 1 buggy and
    2 blocked executions;
  * `-x200` randomized execution never hits it.
