# Gate 50: the park rule, park b23d29a (cb6e5c0..park: e4e1277, 9dc855c, merge b23d29a)

Verdict: **pass on soundness.**  No complete or buggy graph, and no deadlock report, is lost
with the mutex/sem revisit drop in any program I tried.  One major, which is not about
soundness: saved results do not get the promised `tool changed` verdict (M1).  The
futex-requeue-bcast "loss" was really 9 duplicates going away, so the resolve drop can come
back.  TI-35 is real, and next has the same miss on plain counting semaphores, with a much
smaller reproducer.

## Runs (wt-park libmodel.so as built at b23d29a, CDSPASS=lib-next/libCDSPass.so)
- test/regress/run.sh (full, 468 files in 3 shards): 1689 passed, 0 failed.
- test/hybrid/fork-replay.sh: 56 passed, 0 failed.
- test/trust/window-scripts.sh: 53 passed, 0 failed.
- Stress -g -G -v2 programs, park on vs off.  Each run compares the sets of complete and
  buggy graph hashes, leaving out the model thread's plain stores (see the table).
- GenMC 0.x (ref/genmc/build/bin/genmc) on the mutex-only programs.  Complete/blocked:
  abc3 6/1, hold 6/4, dlrf 22/10.  These equal park's complete/buggy-deadlock counts.
  nest gives 24 in GenMC against 20 here, because GenMC also counts co orders of g=1/g=2;
  that is a known model difference.  GenMC cannot express sem_t (its pthread shim clashes
  with semaphore.h), condvars or futexes.
- Brute force (Python, sem chain orders with w_i before p_i and the count never below 0):
  counts for 3 threads at count 2, 4 at 2 and 4 at 3.

| program (scratch adv/) | what it does | complete on/off | buggy on/off | sets |
|---|---|---|---|---|
| abc3.c | 3-thread lock-order cycle | 6/6 | 1/1 (Deadlock) | equal |
| hold.c | T1 locks m and exits holding it; T2 locks m; observer | 6/6 | 4/4 | equal |
| dlrf.c | AB-BA deadlock with atomics read around it | 22/22 | 10/10 | equal |
| assertheld.c | assert fires while T2 waits for the held m | 3/3 | 5/5 | equal |
| semdl.c | sem(1), each thread waits twice; one poster | 12/12 | 6/6 | equal |
| sem2.c | sem(2), 3 waiters, a trywait, assert in critical section | 15864/14964 | 0/0 | on ⊇ off, +900 |
| sem3.c / sem5.c / sem6.c | sem(2)x3, sem(2)x4, sem(3)x4 wait+post | 54/48, 648/486, 1944/1800 | 0 | on ⊇ off; **brute force 54, 648, 1944** |
| semtw.c | sem(2): wait, timedwait, trywait | 558/552 | 0 | on ⊇ off |
| sembug.c | sem(0), producer posts twice, 2 consumers | 2/2 | 8/8 | equal |
| cv.c | mutex+condvar, `if` instead of `while`, 2 consumers | 50/50 | **2/4** | complete equal; buggy: see m1 |
| cvtimed.c (also -T2) | timed condvar wait + re-lock + 3rd locker | 14/14 | 1/1 | equal |
| timed.c | timedlock, trylock-else-lock, lock | 18/18 | 0 | equal |
| rec.c | recursive + error-checking mutex, trylock | 12/12 | 0 | equal |
| nest.c | 2 mutexes nested + flag reads | 20/20 | 0 | equal |
| weak.c -W2 | weak-CAS spinlock beside a mutex | 186/186 | 0 | equal |
| sleephold.c (also -T1) | holder sleeps (times out) holding m; timed condvar elsewhere | 12/12 | 0 | equal |
| mix.c | mutex + sem + condvar broadcast | 14/14 | 0 | equal |
| lk3.c / lk4.c / sem4.c | plain lock or sem(1) chains | 6, 24, 6 both | 0 | equal |

In every on-mode run the complete count equals the number of distinct graph hashes, so there are
no duplicates.  No run printed a replay loss ("replay cannot make progress").

## Soundness of the mutex/sem revisit drop (focus 1)
I found nothing to refute it, and the argument holds.
- **What is dropped.** The drop removes r only when r would read the revisiting write w and
  block: a lock's write part (held) or a sem_wait that leaves the count at 0.  After w is
  added, r is its thread's last event: its po-successors have larger stamps and are not in
  porf(w), because w is not porf-after r.  In the no-drop branch, T stays blocked on w until
  a later freeing write u revisits r, or until the end.
- **Freeing write comes.** In the drop branch, T is unparked after u.  It then reads the end,
  or a stale freeing write as a ghost.  That ghost's write part revisits whichever thread
  took u first, and that read is then itself dropped.  This rebuilds the other lock orders.
- **Freeing write never comes.** The grant runs when nothing else can.  T reads the chain's
  end.  That end is still w, or a write that also blocks; a freeing one would have unparked T.
  So T gets the same probe on the end, and the deadlock check sees the same state, made last.
  The hold, abc3, dlrf and semdl runs show the same deadlock graphs in both modes.
- **-T and timeouts.** The grant comes before any timeout, so a waiter whose holder is asleep
  probes the end.  The holder's later unlock then revisits it (a normal, non-dropped revisit).
  sleephold.c gives the same sets with and without -T1.  A side effect is m3.
- **trylock, timedlock, sem_trywait, sem_timedwait.** These are ATOMIC_TRYLOCK, or a lock
  only when the deadline is forever.  parkDrops requires ATOMIC_LOCK, so they are untouched.
  The timed.c, semtw.c and rec.c sets are equal.
- **Sem counts > 1.** Only a count of 0 blocks.  Park matches brute force exactly (54, 648,
  1944), and next does not (see TI-35).
- **The condvar re-lock** is a plain ATOMIC_LOCK and parks.  The cv.c, cvtimed.c and mix.c
  complete sets are equal.  The buggy difference in cv.c is m1.
- **Duplicates.** The re-added read is fresh and revisitable, which could only add
  duplicates; none was seen.

## Focus 2: futex-requeue-bcast.c: the "9 lost graphs" were 9 duplicates
- **The test build.** I built a copy of park with the resolve drop under an environment gate:
  logs/gate50/rd, trust.cc parkDrops.  For a queue resolve it returns
  queueGiBlocks(wgi, ev.ctid, false).
- **The counts.** next, park and the drop variant all have 461 distinct complete graphs
  (no-model-thread-NA hash).  Their sets are identical: lost 0, gained 0.  next and park
  explore 470 complete executions, but only 461 distinct graphs.  The drop variant explores
  461 executions and 461 graphs.
- **What the 9 extras are.** Each of the 9 hash pairs, e.g. 0a3f2a5a5f4b7129 (executions 123
  and 145 in park), has an identical rf graph once rf is resolved to its source event.  The
  only difference is one materialized model-thread `Wna` (loc ...66A8, val 0) that nothing
  reads.  So next and park explore 9 duplicate graphs here, and the DUPLICATE check misses
  them because its full hash includes that Wna.  The drop removes the duplicates.
- **No loss elsewhere.** No mechanism loses graphs, so nothing carries over to mutex or sem.
  The drop variant was also run on the 77 futex/cv/sem regress programs
  (logs/park/fxreg.list); see logs/gate50/rd.0*.log.  Result: 72 programs built and finished; on every one the complete and buggy sets with the drop equal park's (lost 0, gained 0). The other 5 did not count: 3 preload-allocator* programs did not build in my harness, and script-cut-off.c and sem-aba-libstdcxx.c hit the 60 s limit, so their partial sets are not comparable.
- **Recommendation.** Re-enable the resolve drop.  Fix doc/genmc-mode.md ("leaving it out
  lost graphs"), the parkDrops comment, and the TI-35 entry, which says "dropping ... lost
  9".  Log the duplicate graphs in next as a tool issue.

## TI-35 finding (focus 3)
- **The 35 extra graphs are real.** I recorded park's -g run with `--record` (logs/gate50/ti35;
  361 scripts, outside /tmp).  Each of the 35 park-only graphs replays two ways.
  - `-g --park=off --replay`: 35/35 "outcome matches (complete)" with the trace hash matching.
  - Plain randomized execution `--replay`: 35/35 complete with the trace hash matching and no divergence.
    This is the independent check: randomized execution's own may-read-from rules, not TruSt's consistency.
  - The 35 graph hashes are distinct.  Two of them share a randomized execution trace hash (executions 287
    and 289).  Their rf graphs differ in the order of T2's confirm and T3's leave on queue a,
    so they are distinct executions.
  - So next misses them.  GenMC cannot express futexes, so I skipped it.
- **A smaller reproducer of the same family**, with no futexes: sem3.c, sem_init(&s,0,2) and
  3 threads each doing `sem_wait; sem_post`.
  - Brute force: 54 orders.  park: 54 (0 blocked).  next (`--park=off`): 48 complete and 12
    blocked.
  - sem(3) with 4 threads: brute force 1944, park 1944, next 1800 complete with 144 blocked.
  - The missing graphs show up as "blocked" executions: stale probes that are never revisited.
  - A lead for the root cause: `-v3 --park=off` on sem3.c logs 9 refused revisits of the form
    `revisit #42 by #61: read #42 reads #35, maximal is #-1`.  #42 is a stale sem_wait probe
    (it reads #35, a count-0 write, while #36, a post, was already the end).  maximalExtension
    asks maxKeptWrite about the revisited read itself, gets -1, and refuses the revisit.
  - With park, stale probes are not made, so the path is not taken and the graphs come back.
  - Add sem3.c to TI-35.  Any program whose sem_init count is 2 or more has an incomplete -g
    in next.

## Majors
**M1 (verdicts, not soundness): a saved window result from next compares as `changed`, not
`tool changed`, when a buggy execution carried a stale probe.**
- doc/genmc-mode.md says such results compare as `tool changed`.
- storage._compare_groups treats a result as `tool changed` only if the groups that differ are
  all soft outcomes (blocked, pruned, stalled, ...).  The stale-probe variants of buggy
  executions are buggy groups that go away, so the verdict is `changed: 2 outcome groups
  gone`, with the same bugs.  Agents read that as the program's behaviour changing.
- Reproducer: scratch adv/cv.c (below).  Use the session `seed 5 / window / explore` at state
  0 and compare `--park=off` (which equals next) with `--park=on`.
  - off gives buggy groups 11, 13, 15 and 16.  Group 11 is `T1:blocked T2:blocked@mutex
    T3:done T4:ready`; group 16 is `T1:blocked T2:blocked@mutex T3:ready T4:ready@thread`.
  - on gives only 13 and 15 (as 3 and 4).
  - In -g, the two off-only buggy graphs are the on graphs except that T2's second lock reads
    T3's held lock write (#100) instead of the end.  That is a stale probe, and the bug and
    every other read are the same.
- The same applies to `-g`: "complete and buggy counts unchanged" is false for buggy.  cv.c
  has 4 buggy graphs off and 2 on.
- Fix, either way:
  - Make the soft comparison also cover buggy groups that differ only in a thread's end
    `blocked@mutex` / `blocked@sem_wait` and the progress of other threads.  A simpler version:
    when libmodel changed and the bug set is the same, call a buggy group gone/new `tool
    changed`.
  - Or say in doc/genmc-mode.md and doc/session.md that such results become `changed` (save
    again), and correct "buggy counts unchanged".

```c
#include <pthread.h>
#include <assert.h>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t c = PTHREAD_COND_INITIALIZER;
static int items;
static void *prod(void *p) { for (int i = 0; i < 2; i++) { pthread_mutex_lock(&m); items++; pthread_cond_signal(&c); pthread_mutex_unlock(&m); } return 0; }
static void *cons(void *p) { pthread_mutex_lock(&m); if (items == 0) pthread_cond_wait(&c, &m); assert(items > 0); items--; pthread_mutex_unlock(&m); return 0; }
int main(void) { pthread_t a, b, d; pthread_create(&a, 0, prod, 0); pthread_create(&b, 0, cons, 0); pthread_create(&d, 0, cons, 0); pthread_join(a, 0); pthread_join(b, 0); pthread_join(d, 0); return 0; }
```

## Minors
- m1: doc/genmc-mode.md, "complete and buggy counts are unchanged", is wrong both ways.
  Buggy can fall (cv.c 4→2, stale-probe variants), and complete can rise where next missed
  graphs (sem count ≥ 2, futex-requeue-cross).
- m2: At a buggy end, `ends`, `explain` and `state` show a thread parked on a held mutex as
  `T2:ready` (it was `blocked@mutex`).  This is documented, but agents read it as runnable.
  Consider `parked@mutex`.
- m3: The grant runs before timeouts.  So when the holder sleeps or is in a timed wait, the
  waiter probes the held end, and the later unlock revisits it.  sleephold.c still has 6
  stale-probe blocked graphs with park on (30 off).  This is harmless; timing out first
  would remove them.
- m4: park_blocks runs for every thread at every selectThread.  For queue kinds that means
  chainEnd plus queueStateBlocks, which may call cvComputeState.  It is cheap here (see wall
  time), but it is a per-step cost on futex-heavy programs (perf-deferred).
- m5: script-cut-off.c times out at 60 s in -g -G -v2 (2008 graphs or more); that is not a
  regression, only a note for the comparison harness.

## Constraints
- **Windows.** A window with a frozen holder (scratch adv/winfrz.c, `--window-at=winfrz.c:17
  --window-threads=w2,w3[,main]`) gives the same counts on and off: 3 executions, 1 stalled,
  2 pruned, with the stall naming the frozen holder.
  - Full threads: on gives complete 2 / blocked 1 / pruned 6; off gives 2 / 6 / 6.
  - `--window 6 --seed 2`: on gives 5 / 7 / 11; off gives 5 / 20 / 9.
  - The grant skips idle and stopped threads, and the window-finish path turns park off.
- **Randomized execution** is untouched: park_blocks is only reached from TrustDriver::selectThread, and
  chain_read only filters under trust->curFresh().
- **Scripts** record `--park=off` only when it is off in -g or a window.  A `want` thread
  (a script's step) and replays skip the park, so old scripts' end probes still replay
  (regress, fork-replay and window-scripts all pass).

## Wall time (focus 5), best of 3, -g -M genmc, same binary (on / off / lib-next)
| program | on | off | next | complete/blocked on → off |
|---|---|---|---|---|
| ipr/lock-nested | 241 ms | 303 | 297 | 12/52 → 12/108 |
| saver/spin-lock0 | 154 ms | 209 | 206 | 6/24 → 6/137 |
| ipr/lock-inplace20 | 17 ms | 19 | 18 | 3/0 → 3/3 |
| ipr/lock-inplace3 locks.c | 23 ms | 21 | 20 | 0/4 both |
| infr/malloc-mutex0 | 13 ms | 12 | 13 | 1/0 both |
| hybrid/scale-mutex.c | >120 s | >120 s | >120 s | times out in -g in all three (too big for a -g timing) |
| adv/lk4.c | 163 ms | 266 | 271 | 24/0 → 24/124 |
| adv/dlrf.c | 30 ms | 50 | 47 | 6/0 → 6/19 (stops at the first bug, no -G) |
| adv/sem5.c | 2.87 s | 2.63 s | 2.61 s | 648 vs 486 complete (brute force 648) |
| adv/cv.c (-G) | 438 ms | 801 | | |
| adv/sem6.c (-G) | 9.6 s | 9.1 s | | 1944 vs 1800 complete (+8% graphs) |

Time is not worse on lock-heavy programs.  The semaphore cases are slightly slower only
because they explore the graphs next missed.

## Scratch and logs
- Logs are in logs/gate50/: regress.0*.log, fork-replay.log, window-scripts.log, rd.0*.log,
  and ti35/ (the recorded scripts and on.out).
- The drop-variant build was logs/gate50/rd.  It was removed after the run.  The patch: in
  parkDrops, before the ATOMIC_LOCK test, if `getenv("GATE50_RD") && a->get_type() ==
  ATOMIC_CV_RESOLVE && q == Q_NONE && <the location's condvar state>->queue`, return
  `queueGiBlocks(wgi, ev.ctid, false)`.
- Stress-test sources and the on/off comparison script are in logs/gate50/adv/ and
  logs/gate50/cmp.sh.  (Paths written as "scratch adv/" above are these.)
