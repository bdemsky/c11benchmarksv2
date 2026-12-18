# Re-review of the condition variable in design v3 (rev 3.1, §3.3)

Scope: `mode-switch-design-v3.md` §3.3 and what it uses (§2, §3.5, §3.6,
§3.8, §5.1, §5.3).  Design review only; no C11Tester code was changed.
Code read: `wt-next` at 8078ac8 (the design cites 6c88472; line numbers
below are the current ones).

## Verdict: needs these fixes (no rethink)

The core of §3.3 is sound.  A chain whose state is (waiting, signalled),
consume and leave as chain RMWs, `TW_PICK` re-adding the notify write as
new, and "a non-default pick is never deleted" together explore every
consistent graph of the encoding exactly once.  I checked this in a paper
model of the driver on 21 condvar programs (method below), including
`cv3.c` and a program that exercises the pick-maximality rule.

Before step 10 the specification needs four fixes, and I recommend one
simplification:

| | problem | effect if left | evidence |
|---|---|---|---|
| P1 | a ghost notify must push its picks | an observable outcome is lost | model, program `gp` |
| P2 | `TW_PICK` must be pushed before the write's backward revisits | revisits lost without any message | model, program (a) |
| P3 | windows: a waiter whose wakeup is pending at the cut; the cut's count | resolve undefined; "exhaustive" either never or wrongly reported | analysis |
| P4 | the spurious-wakeup flag hides lost-wakeup deadlocks | (e) reports no deadlock under the flag | model |
| S1 | resolve only when randomized execution would resume the thread (no condvar probes) | 1.2x to 3.2x more executions, plus special cases in the driver | model |

Smaller gaps are P5 to P9.  A second, larger simplification (S2) removes
the unobservable consume orders and gave 2.2x to 13x fewer executions in
the model.

## Method

* **Model.**  A Python model of the driver: frames, stamps, replay,
  `chooseRF`, `calcRevisits` and `maximalExtension` after `trust.cc`, with
  the chain, probe, ghost and pick rules of §2 and §3.3.  It is not
  C11Tester code.
* **Fidelity.**  On mutex-only programs it gives the real `-g` counts:
  two lock/unlock threads 2 complete, 2 blocked, 1 pruned; three threads
  6, 15 and 11 (real `-g -v1` on `m3.c`: 6, 15, 11).
* **Oracle.**  A brute-force enumeration of all interleavings of the same
  encoding.  The model must produce exactly the oracle's complete and
  deadlock graphs, each once.
* **"pthread-level" count.**  Graphs after forgetting what no program can
  observe: the order of consumes and leaves, and which "no waiter" state a
  lost notify read.
* **Not modelled:** windows and prefixes, the repeated-timeout rule (so no
  timed wait inside a loop), SC, thread create and join.  The window
  findings (P3) are analysis only.
* **Real tools.**  Today's word encoding (`-G`) and GenMC v0.20 were run on
  C versions of the programs.
* Files: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/cv-rereview/`
  (`sim.py`, `table.py`, `variants.py`, `c/`, `g/`).  The scratchpad is not
  durable; the programs are listed at the end.

## Answers to the five questions

1. **Every interleaving, exactly once?**  Every consistent graph of the
   encoding, yes, with P1 and P2 fixed.  Not every pthread execution once:
   one pthread execution is 1 to 4 graphs in these tests (n! for a
   broadcast to n waiters), because consume is a chain RMW (the design's
   Rk (ii)).  Per case:
   * signal against broadcast, a notify with no waiter, a timeout racing a
     signal, two condvars on one mutex: correct in the model;
   * spurious wakeups: P4;
   * destroy and re-init: not specified (P7).
2. **The window cut.**  The count is not defined.  Read literally it is
   safe but almost never 0; the obvious refinement claims "exhaustive"
   wrongly.  The cut is avoidable (P3).
3. **Rebuilding the tables.**  Deterministic, and it agrees with the graph,
   given that picks are forced from `aux` and the default pick is the head
   of the waiter list.  Two places skip the chain today (P5, P6).
4. **Futex and semaphore.**  Nothing breaks.  They inherit P1 and P2, and
   they gain most from S1 and S2 (P9).
5. **Simpler alternatives.**  S1 is randomized execution's own sleep/wake.  S2 makes
   "signalled" the per-thread `wakeup_state` instead of chain state.

## Problems

### P1. A ghost notify must push its picks

§2.7 pushes `TW_PICK` "when the write is added as a new event".  §2.3 says
a stale state-changing operation records a ghost write and does *not* run
the randomized execution action.  `pickNotify` is called from the randomized execution action
(`execution.cc:1190`), so the natural implementation pushes no picks for a
ghost.

Program `gp` (T0 always joins before T1, so the default pick is T0):

```c
T0: lock(m); go = 1; r0 = timedwait(c, m); unlock(m);
T1: lock(m); if (go) { wait(c, m); seen = x; } unlock(m);
T2: signal(c); lock(m); x = 1; unlock(m); signal(c);
```

Real execution: both wait; the first signal wakes T1, which reads `x == 0`;
the second signal wakes T0 before it times out.  Outcome `r0 == 0 &&
seen == 0`.

Trace in the driver (ctids T0 2, T1 3, T2 4; the mutex steps are left
out):
1. T0 joins (J0) and its resolve leaves at once (Lv0 reads J0).
2. T1's join reads the stale J0: ghost, which revisits Lv0's read.  Now
   Lv0 reads J1, state {T0, T1}.
3. T2's first notify N1 reads the chain end {T1}.  Its other candidate is
   the stale J1 {T0, T1}, which Lv0 already read: a ghost.
4. The ghost's default pick is T0.  Its revisit makes T0 consume: `r0 == 0`,
   but then T1 is woken only by the second signal, after `x = 1`.
5. Only the ghost with pick T1 gives the outcome.  Without a `TW_PICK` for
   the ghost it is never built.

Model: 123 complete and 26 deadlock graphs, 8 outcomes.  With no picks on
ghosts: 89 complete, 7 outcomes, the one above missing.

A ghost also needs the *state* at the stale write to compute its own value
and its waiters.  §2.3 defines `prim_outcome` for a mutex only.

**Fix.**
* §2.7: "A `TW_PICK` item is pushed per other waiter for every notify
  write added as new, applied or ghost.  Applying it re-adds the write as
  new: again a ghost, with its revisits, and then the prune."
* §2.3: "Each condvar chain record stores its delta (thread joined, victim
  or victims moved, thread left, thread consumed).  `prim_state(cv, Q)`
  undoes deltas from the chain end.  The pick of a ghost is taken from
  that state, not from `condvar_waiters_map`."

### P2. `TW_PICK` must be pushed before the write's backward revisits

The work stack is LIFO, and every item cuts the frame's graph in place.
This is correct only if cut stamps never decrease in push order.
`TW_PICK` cuts to the notify's read (stamp s-1); the revisits of the same
write cut to s.

Program (a), first execution, if the picks are pushed after
`calcRevisits`:
1. N.w (stamp s, pick W1) is new.  `BACKREV(P2 := s)` is pushed, then
   `TW_PICK(W2)`.
2. `TW_PICK` pops first.  `cutTo(s-1)` removes N.w; the re-added write
   gets a fresh stamp.
3. `BACKREV(P2 := s)` pops.  No event has stamp s.  P2's rf dangles, and
   the replay ends in `prune("recorded reads-from is not consistent")`.

Model: 5 revisits lost this way and 10 of the 12 graphs found, with no
message.

**Fix.**  §2.7: "The picks are pushed before `calcRevisits` runs for the
write (`trust.cc:693`).  Invariant for every work item: cut stamps are
non-decreasing in push order."  An assertion in `popWork` that the write
of a `TW_BACKREV` is still in the graph would catch a violation.

### P3. Windows: wakeups pending at the cut, and the cut's count

**(a) A waiter that randomized execution already woke.**  Randomized execution times a waiter out in
`wake_up_sleeping_actions` (`execution.cc:429`): it leaves the list, gets
`wakeup_state` and `ETIMEDOUT`, and resumes later with no action
(`model.cc:1001`).  At a cut between the two, the thread is in neither
*waiting* nor *signalled*.  §5.1 item 3 says its first window event is its
resolve, and §3.3 defines no outcome for that state.  A signalled waiter
that has not resumed has the same problem unless *signalled* is rebuilt
from the tables.

**Fix.**  §5.1 item 3: "A thread whose `wakeup_state` is set at the cut
has already left the condition variable.  It resumes as in randomized execution, with
no chain event.  The cut state of a condvar is (`condvar_waiters_map`,
empty), written as one synthetic chain write that every window operation
can read."

**(b) The count.**  §5.3 counts "the candidates that only the cut
rejected" but does not say which.

*Literal reading: every §2.3 candidate that is a prefix write other than
the chain end.*  Prefix: W1 and W2 wait.  Window: T3 does
`lock; signal; unlock`.  W1's resolve has the stale candidate J1 (its own
join); the cut rejects it.  Report: "exhaustive modulo prefix-first order
(1 candidate rejected)".  Nothing real was lost: W1 reading J1 is a
blocked junk graph.  Any window with a parked waiter that is not the last
joiner reports a loss.

*Refined reading: skip candidates that cannot give a consistent execution
(a stale probe; an RMW on a prefix write that a prefix RMW already
read).*  This is wrong, because the prefix chain has no leave records:

```c
T1: lock(m); timedwait(c, m); unlock(m);     // times out
T2: lock(m); wait(c, m); unlock(m);
T3: lock(m); unlock(m); signal(c);
```

Randomized execution prefix, in order: T1 waits (J1); T3 locks and unlocks; T1 times out
(no action) and finishes; T2 waits (J2).  Cut before T3's signal N.
* Pure `-g` candidates of N: J1 {T1} is hb-before N and is the bound; the
  state after T1's leave, {}; J2 {T2}.
* Reading {} is a lost signal, and T2 deadlocks.  That execution extends
  the prefix graph.
* The recorded chain is init, J1, J2.  The only rejected recorded candidate
  is J1, an RMW on a write the prefix already consumed.  The refined count
  is 0 and the window reports "exhaustive" with one outcome.  The deadlock
  is missing.

I found no wrong "exhaustive" under the literal reading: a count of 0
means the window operation is hb-after the last recorded chain write, and
later unrecorded states only remove waiters.

**Fix (preferred): remove the cut.**  It exists only because randomized execution does
not record leaves and consumes.  Append a chain record (thread, kind, the
thread's clock vector) in `remove_condvar_waiter` (`execution.cc:460`,
reached from all three timeout paths) and in the wake-up branch
(`model.cc:1001`) when the pending action is a wait.  That is one append
per wakeup, the cost §3.3 already accepts per wait and notify.  Prefix
chains are then complete, as mutex chains are; window operations use §2.3
unchanged; nothing is counted.  With S2 only the leave needs a record.

**Fix (if the cut stays).**  State the literal reading, and word the
report as "n stale prefix states not read", since most of them are not
lost executions.

### P4. The spurious-wakeup flag hides lost-wakeup deadlocks

§3.3: the flag "turns every untimed wait into a timed one with no
deadline".  A timed wait leaves whenever it would block, so a waiter that
would block forever leaves instead.

Program (e) under the flag, in the model: 7 complete graphs and 0
deadlocks.  Without the flag: 3 complete, 1 deadlock.  A spurious wakeup
is permitted, never guaranteed, so the deadlock is still a behaviour of
the program.  Inside a `while` loop the repeated-timeout rule blocks the
waiter after `-T` wakeups and the deadlock is found; the loss is at waits
outside a retry loop.

§2.2 I3 and §2.7 already call spurious a recorded flag, which contradicts
"timed with no deadline".

**Fix.**  Either document it ("with the flag, a wait outside a retry loop
never deadlocks; run without the flag as well"), or make the wakeup a
recorded choice like `TW_WEAKFAIL`: default "stays", alternative "leaves",
not maximal, with a budget per execution.  The second needs its own
validation.  My quick model of it did not agree with the oracle, so I do
not propose a specification for it.

### P5. The driver's timeout path skips the chain

`selectThread` wakes a sleep-set thread when nothing else can run and
calls `remove_condvar_waiter` directly (`trust.cc:519-524`).  In step 10 a
timed wait becomes `ATOMIC_TIMEDWAIT` in `-g` (today `trust_timed_wait`
takes its place, so the branch at `execution.cc:1128` is unreachable in
`-g`: this answers Rk (iii)).  That path would then remove a waiter with no
leave event, which breaks I2.

An untimed waiter can also be in the sleep set at a cut: randomized execution chose a
spurious wakeup for it (`execution.cc:1110-1116`).

**Fix.**  §3.8: "In TruSt mode a waiter leaves only through the leave RMW
of its resolve.  The sleep-set branch of `selectThread` handles
`THREAD_SLEEP` only.  An untimed waiter that is in the sleep set at a cut
is untimed in the window unless the flag is set."

### P6. A timed wait that has already expired joins nothing

Randomized execution returns `ETIMEDOUT` from an expired `ATOMIC_TIMEDWAIT` without
joining (`execution.cc:1128-1147`).  The action is still a wait, so "the
chain is the executed wait/notify actions" (§2.1) would count it as a
join.

**Fix.**  §2.1: "An expired timed wait is a release of the mutex only: no
condvar chain record."

### P7. Init and destroy are not specified

§3.1 covers `pthread_mutex_init` on an object that has a chain.  §3.3 says
nothing for condvars.  `pthread_cond_destroy` deletes the model object
(`pthread.cc:903-913`), and the next `cond_init` may get the same
snapshot-heap address.  `condvar_waiters_map` and the chain are keyed by
that address, so the new object inherits the old one's entries.

**Fix.**  §3.3: "Destroy ends the chain: it erases the chain and the
waiter-list entry, and reports a bug if *waiting* or *signalled* is not
empty.  `pthread_cond_init` on an object that has a chain is a plain chain
write of the empty state, in both modes, as for a mutex."

### P8. The `cv3.c` walkthrough is not what the driver does

Step 1 says N.w revisits P1 in the first execution.  It does not: P1 reads
J1, but the maximal kept write is J2, which is in N.w's porf-prefix
(model: "read #5 reads 3, maximal 9").  P1 := N.w is reached through the
frame that J2.w's revisit of P1 creates.  The assertion is still found.
Anyone checking a `-v3` log against the text will see a mismatch.

Likewise §2.5 says a replay never violates I1.  It does, as today:
revisits build graphs in which two RMWs read one write, and the replay
prunes them (1 of the 11 prunes for three mutex threads).  The text should
say this is expected.

### P9. Cost; futex and semaphore

Executions per result graph in the model (complete + deadlock + blocked +
pruned):

| program | graphs | §3.3 eager | S1 | S2 graphs | S2 |
|---|---|---|---|---|---|
| (a) two waiters, one signal | 12 | 154 | 81 | 10 | 68 |
| (b) two waiters, broadcast | 16 | 186 | 136 | 10 | 85 |
| `cv3` | 8 | 103 | 46 | 8 | 46 |
| (d) two consumers, two producers | 104 | 2649 | 1597 | 60 | 999 |
| three waiters, two signals in one critical section | 648 | 33165 | 10324 | 168 | 2588 |

The last row is the shape of `FUTEX_WAKE(2)` with three waiters.  Futex
and semaphore always notify under `q.m`, so their only unordered chain
operations are consumes: all of that cost is unobservable order.

Other notes on §3.5 and §3.6:
* `wq_wake` signals k times (`sysfutex.cc:133-135`), so k picks are
  explored in every order, though only the set matters.  One notify that
  moves k waiters with a subset pick would do.
* Coverage change to document: today's `-g` wakes every registered waiter
  on any wake, so it finds bugs that need an extra wakeup.  The new exact
  count finds those only under the spurious flag (P4).
* §3.5 (a) is already done (`sysfutex.cc:66-92`).
* The value check as a model load, and the counters under `q.m`, are
  correct as designed.

## Simplifications

### S1. Resolve when randomized execution would resume the thread (recommended)

Randomized execution puts a waiter to sleep and a notify wakes it.  With *signalled* in
the chain state, a consume reads the chain end, so the first review's
objection to a lazy resolve (a forced rf that fails `maximalExtension`) no
longer applies.

**Spec change, §3.3 "resolve".**
* "The resolve runs where randomized execution resumes the thread: when its
  `wakeup_state` is set by a notify, and at any time for a timed waiter.
  An untimed waiter that is not signalled has no event and is not
  runnable.  There is no condvar probe."
* "Candidates of an untimed waiter's resolve: only the chain writes in
  whose state it is signalled."
* §5.1: "An end state may have waiters parked in the tables."  Deadlock is
  randomized execution's own test.
* §2.5: the replay special case for a parked resolve is not needed for
  condvars; a consume's rf source has executed exactly when
  `wakeup_state` is set.

Model: the same graphs as eager on all 21 programs, none missed or
duplicated.

A warning for step 14: applying the park rule to eager condvar probes by
skipping revisits whose value still blocks loses executions (model: `cv3`
loses its assertion).  S1 gets the benefit without that.

### S2. "Signalled" is the thread's wakeup flag, not chain state

This is closer to randomized execution's tables: the chain state is exactly
`condvar_waiters_map`, and the wake is `Thread::wakeup_state`.

* Chain state: the waiter list only.
* Notify: an RMW on the chain that removes the victim, plus a plain write
  of 1 to a per-wait *ticket* location (the model of `set_wakeup_state`).
  A broadcast writes one ticket per waiter.  Picks as in §2.7.
* Untimed resolve: a read of the ticket, scheduled when the flag is set.
  It reads the notify's write, which is the latest write to that
  location, so `maximalExtension` needs no special case.  No consume RMW.
* Timed resolve: a read of the ticket.  If it reads 0, a leave RMW follows
  as a separate step, whose candidates are the chain states in which the
  thread still waits.
* A chain write revisits a leave's read only if the thread still waits in
  that write's state.

Model: none missed or duplicated on all 21 programs, including the timed
ones.  Graph counts equal the pthread-level counts for untimed programs
whose notifies are under the mutex.  What remains is a lost notify that
can read several "no waiter" states, and the order of leaves, which are
still chain RMWs (`t2`: 28 graphs for 24; `gp`: 100 for 69).  A ghost
notify then writes two locations and both need `calcRevisits`.  I would
do S1 in step 10 and S2 as the fallback §3.5 already plans for futex
cost.

## Checked and found sound

* **Picks.**  The default is the head of the waiter list, which is the
  smallest join stamp because chain order equals stamp order for writes.
* **"A non-default pick is never deleted" (Rk (i)).**  Needed and loses
  nothing.  Program `pd` below: 158 graphs, each once.  With the rule
  removed, 329 executions and 111 duplicated graphs.
* **The litmus set planned for step 10 does not test that rule.**  On (a),
  `cv3`, `t2` and three-waiters-two-signals the model gives identical runs
  with and without it.  A revisit from another object must delete a notify,
  as in `pd`.
* **Timeout against signal.**  Both outcomes, and "signal taken by the
  timed waiter, the other waiter deadlocks", are found.
* **Notify with no waiter; two condvars on one mutex.**  Exact.
* **Deadlocks.**  Every deadlock graph of the oracle is found, also when
  several waiters probe before the last chain write.

## GenMC

GenMC v0.20 has condvar events but does not expose them: the wrappers in
its `pthread.h` are commented out, and the header declares
`__VERIFIER_cond_bcast` while the interpreter implements
`__VERIFIER_cond_broadcast`.  Calling the internals directly shows its
model: a signal is a relaxed write of 1, and a wait is unlock, a read,
`assume(v > 0)`, lock.  Signals are never consumed, and a wait that starts
after a signal returns.  So GenMC cannot see a lost wakeup, and its counts
are not a reference.

| program | GenMC v0.20 (`-rc11 --check-liveness`) |
|---|---|
| (a) | 16 complete, 5 blocked, no error; both waiters wake on one signal |
| (b) | 16 complete, 5 blocked, no error |
| (c) signals not under the mutex | 2 complete, no error |
| (c) signals under the mutex | 7 complete, 1 blocked, no error |
| (d) one consumer, one producer | 2 complete, 1 blocked |
| (d) two consumers, one or two producers | no result in 300 s |
| (e) | 3 complete, 1 blocked, no error: the deadlock is missed |
| (e2) | assertion violation reported |

## Expected counts (step-10 acceptance)

Binding: the complete and deadlock columns for the §3.3 encoding, per
outcome.  They do not depend on eager against S1.  The pthread-level
column is what S2 should give.  "Word" is today's `-G` on the C program
(complete / buggy).  The blocked and pruned totals of P9 are model
predictions, not requirements.

Hand-derived: (a), (b), both (c), one-consumer (d), (e), `t1`.  The
others are from the oracle only.

| program | outcome | §3.3 graphs | pthread-level | word |
|---|---|---|---|---|
| (a) | deadlock, neither woke | 2 | 2 | |
| | deadlock, W1 woke | 5 | 4 | |
| | deadlock, W2 woke | 5 | 4 | |
| | total | 0 + 12 | 0 + 10 | 0 / 20 |
| (b) | complete, both woke | 8 | 4 | |
| | deadlock, only W1 woke | 3 | 2 | |
| | deadlock, only W2 woke | 3 | 2 | |
| | deadlock, neither woke | 2 | 2 | |
| | total | 8 + 8 | 4 + 6 | 16 / 12 |
| (c) not under mutex | complete | 3 | 2 | 3 |
| | deadlock (both signals first) | 1 | 1 | 1 |
| (c) under mutex | complete | 4 | 3 | 4 |
| | deadlock | 1 | 1 | 1 |
| (d) 1 consumer, 1 producer | complete | 2 | 2 | 2 / 0 |
| (d) 2 consumers, 1 producer | deadlock (one consumer left) | 10 | 10 | 0 / 14 |
| (d) 2 consumers, 2 producers | complete | 104 | 60 | 328 / 0 |
| (e) | complete | 3 | 3 | 3 |
| | deadlock: **must be reported** | 1 | 1 | 1 |
| (e2) | complete, no underflow | 100 | 56 | |
| | complete, underflow: **must be found** | 4 | 4 | |
| `cv3` | deadlock, neither woke | 4 | 4 | |
| | deadlock, W1 woke | 2 | 2 | |
| | deadlock, W2 woke, assertion | 2 | 2 | |
| `t1` | complete, returns 0 | 1 | 1 | |
| | complete, `ETIMEDOUT` | 3 | 3 | |
| `t2` | complete, timeout and W2 woke | 25 | 14 | |
| | deadlock, timed waiter took the signal | 5 | 4 | |
| | deadlock, timeout, W2 not woken | 7 | 6 | |
| `gp` | 8 outcomes, with `r0 == 0 && seen == 0` | 123 + 26 | 54 + 15 | |
| `pd` | deadlock | 158 | 130 | |
| two condvars, one mutex | complete + deadlock | 20 + 26 | 20 + 26 | |
| 3 waiters, 2 signals | deadlock | 648 | 168 | |

Notes:
* Derivation of (a) at pthread level, with A1 and A2 the lock-and-wait
  sections and S the signal section: S first, 2 orders; A1 S A2 and
  A2 S A1, 2 each (the woken waiter's relock against the other's join);
  both joined, 2 join orders x 2 victims.  Total 10.  The encoding adds
  one graph to each "S between the joins" case (consume against the later
  join): 12.
* Count programs must not stop at an `assert`.  The graph at the stop
  depends on the schedule, so (e2) and `cv3` set a flag in the counted
  versions.
* The duplicate-graph check of step 10 must be on for all of these.

### Programs

`m`, `c`, `c2` are one mutex and two condvars.  Every thread is created by
`main`, which joins them, in the order listed.

```c
W(i):  lock(m); wait(c,m); woke_i = 1; unlock(m);
(a)    W(1); W(2);  lock(m); signal(c); unlock(m);
(b)    W(1); W(2);  lock(m); broadcast(c); unlock(m);
(c)    W(1);  signal(c); signal(c);                      // not under the mutex
       W(1);  twice { lock(m); signal(c); unlock(m); }   // under the mutex
(d)    consumer: lock(m); while (items == 0) wait(c,m); items--; got++; unlock(m);
       producer: lock(m); items++; signal(c); unlock(m);
       1+1, 2+1 and 2+2 consumers + producers, consumers first
(e)    T0: lock(m); r = ready; unlock(m);
           if (!r) { lock(m); wait(c,m); unlock(m); }  done = 1;
       T1: lock(m); ready = 1; unlock(m); signal(c);
(e2)   two of: lock(m); if (items == 0) wait(c,m);
               if (items == 0) underflow = 1; else items--;  unlock(m);
       then two producers
cv3    the first review's program; W2 sets a flag where it asserted
t1     T0: lock(m); r = timedwait(c,m); unlock(m);   T1: lock(m); signal(c); unlock(m);
t2     t1's T0; W(2); t1's T1
gp     see P1
pd     T0: signal(c2);  W(1);  W(2);  T3: signal(c);
       T4: lock(m); wait(c2,m); unlock(m);
two condvars:  W on c; W on c2; locked signal on c; locked signal on c2
3 waiters:     W(1); W(2); W(3);  lock(m); signal(c); signal(c); unlock(m);
```

## Decisions for step 10 (user, 2026-12-11)
- **Notify synchronization: C++ semantics.** A notify does not synchronize with the waiter it wakes; only the mutex carries happens-before, in both modes. Document the POSIX difference, and offer an option that adds the notify-to-waiter edge in both modes (off by default).
- **The plan:** §3.3 with fixes P1-P3 and simplification S1. Spurious wakeups are off in -g by default and documented (P4). The acceptance tests are §7 step 10 plus the counts above and the `pd` program.

## Lessons from step 8 (mutex chains, hyb8-mutex) for step 10
- At window open, a thread randomized execution parked must be woken (a condvar waiter through its probe or resolve).
- A chain's init write and per-object records must be allocated in randomized execution before the fork.
- Randomized execution must record each chain read's rf whenever a recorder or script is active: joins, leaves and picks too.
- Probes and resolves must be invisible to script step counts, the trace hash and window step counts.
- The deadlock check (region_reads_latest) must be chain-aware for condvar waits.
- Store per-record deltas so a ghost can compute the condvar state (P1). The hook is in 4bac256.
- P5: restrict selectThread's sleep-set branch (trust.cc ~519) to THREAD_SLEEP.
- (gate 20) Condvar blocking steps need the probe-step treatment: recorded as `T rf=W probe`, followed by -g, skipped by randomized execution. Any chain init write is matched by identity, not by value width.
