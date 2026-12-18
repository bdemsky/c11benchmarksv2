# Review round 4, timed waits / virtual clock / randomized execution memory / -G / -M (wt-review4 @ 62dd0cf), 2026-12-10
Scope: git diff 21f8ee0 62dd0cf, the parts listed in the task (timed waits and clocks, randomized mode memory,
-G past a bug, -M rc11|genmc).  Tree not modified.
R = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review4/timed
Build+run: `$R/b.sh file "<opts>" ...` (EXTRA=-D..., SUF=<exe suffix>, TMO=secs, RAW=1 N=<lines> for unfiltered
output; it sets ulimit -v 8000000 and timeout -s KILL).  `$R/b3.sh` is the same against wt-review3 @ 21f8ee0
(used to tell regressions).  b.sh's default filter keeps only the first 14 matching lines: use RAW=1 where
the summary is needed after many bug reports.

Checked and clean: test/regress/run.sh with the review plugin: 360 passed, 0 failed.  Round-3 reproducers
to1-to9, ck1, cvs, k19 (-g) and w1/w4/w5, y1/y3/y6, c2/c4/c5/c7/c8 (randomized execution) behave as fixed, except
where a finding below says otherwise ($R/r3/).  -M genmc against GenMC (compare.py, which passes -M genmc):
300 random SC-heavy atomic programs ($R/gen/sc1, $R/gen_sc1.out) all OK; 150 with mutexes/trylocks
($R/gen/sy1, $R/gen_sy1.out) 147 OK, 3 "c11tester timeout" at 20 s that are only slow (g4202_020.c: 10654
complete in 49 s, GenMC 10654 in 0.3 s; same count and time at 21f8ee0, so not a regression of this round).

## Major

1 -g: a polling loop that re-stores the same value each iteration blocks for good; every execution is
  lost (regression of the "effective write" rule).
  trust.cc:1203 (noteWindowWrite: a plain store's "value before" is the thread's own previous store, not what
  the location holds), with execution.cc region_reads_latest (a thread whose own region write is no longer
  mo-maximal is never resumable).  T: `while (!stop) { x = 1; usleep(1); }`, main five times: `x = 0;
  while (x == 0) usleep(1);`, then stop.  T's store counts as no effect although main overwrote x in
  between, so T blocks after -T timeouts (3 stores); main needs 5.  T is never resumed (its store is not
  latest), main is resumed 8 times in vain.
  Repro $R/a1.c: `EXTRA=-DBUG SUF=b $R/b.sh a1.c "-g" "-x 5"`
  observed -g: complete 0, blocked 1958, buggy 0 (assert(0) after the loop never reached); -x 5: assertion
  hit in every execution.  expected: the assertion reported.  wt-review3 (`EXTRA="-DBUG -DNR=3" SUF=r3
  $R/b3.sh a1.c "-g"`): buggy 1 after 1 execution.  `-g -T 4` does not finish in 120 s.

2 -g: a loop whose effect is a mutex-protected plain variable is taken for effect-free and blocked;
  every execution is lost (regression of the same rule).
  trust.cc:1171-1230 (iterationEffective sees only atomic writes; lock+unlock is "no effect", the plain
  `counter++` under the lock is invisible).  Producer: `for (i<5) { lock; counter++; unlock; usleep; }`,
  consumer: `for (;;) { lock; c = counter; unlock; if (c >= 5) break; usleep; }`.  The producer blocks after
  -T timeouts and is not resumable (the consumer's later lock/unlock makes its unlock non-maximal).
  Repro $R/a2.c: `EXTRA=-DBUG $R/b.sh a2.c "-g" "-x 3"`
  observed -g: "TruSt: complete executions: 0, blocked 58, pruned 23, buggy 0"; -x 3: assertion every time.
  expected: assertion reported.  wt-review3 (`EXTRA=-DBUG SUF=r3 $R/b3.sh a2.c "-g"`): buggy 1.

3 -g: a retry loop with more than 16 timed call sites, or more than 16 written locations, per iteration is
  never bounded: -g hangs, and a lost wakeup behind it is not reported.
  trust.h:345 (TO_KEYS = 16, TO_WIN = 16); trust.cc:1281 (17th key: "start over", counts reset every
  iteration), trust.cc:1204/1210 (17th location: dirty = effective).
  Repro $R/k1.c (worker sem_trywait()s NS semaphores, then usleep; key = semaphore + call site):
  `EXTRA=-DNS=8 SUF=8 $R/b.sh k1.c "-g"` -> complete 2, blocked 1, 0.02 s;
  `EXTRA=-DNS=17 SUF=17 TMO=60 $R/b.sh k1.c "-g"` -> killed at 60 s (exit 124).
  `EXTRA="-DNS=8 -DLOST" SUF=l8 ...` -> Deadlock detected (correct, nobody posts);
  `EXTRA="-DNS=17 -DLOST" SUF=l17 TMO=60 ...` -> killed at 60 s, no deadlock report.
  Repro $R/k2.c (poll NM mutex-protected flags, then usleep): NM=8 and NM=16: complete 3, blocked 7, 0.03 s;
  `EXTRA=-DNM=17 SUF=17 TMO=40 $R/b.sh k2.c "-g"` -> killed at 40 s.

4 -g: a correct bounded grace-period loop of more than ~18 polls is reported as a deadlock.
  trust.h:423 (TRUST_RESUMES 8: -T + 8*-T timeouts at most), model.cc:531 (the message no longer says
  "raise -T").  Documented in doc 4.5 as the cap, but the verdict is a false bug on a common pattern, and
  exploration stops at it.  main: `for (i = 0; i < 50 && !ready; i++) usleep(1000); go = 1; join`, worker:
  `while (!go) usleep(1000); ready = 1`.
  Repro $R/b1.c: `$R/b.sh b1.c "-g" "-x 5"`
  observed -g: "[BUG] Deadlock detected (... a thread's retry loop kept timing out with nothing changing)",
  buggy 1 of 1; -x 5: 5 bug-free.  With `-DNR=15`: complete 3, blocked 1, no bug.  expected: no bug.

5 -G: when two threads stop at a crash (SIGSEGV or abort, i.e. park_after_bug from the signal handler),
  exploration repeats executions and reports crashes the program does not have.
  model.cc:71-82 (handle_crash -> park_after_bug inside the handler), model.cc:91.  Two threads each read a
  flag and fail if it is 0.  With assert() (parked from assert_user_bug) the result is right: 5 executions,
  complete 2, buggy 3.  The same program failing through abort() or a null store:
  Repro $R/g1.c: `for m in 0 1 2; do EXTRA=-DMODE=$m SUF=m$m $R/b.sh g1.c "-G"; done` (RAW=1 for details)
  observed MODE=0 (assert): Total 5, complete 2, buggy 3.  MODE=1 (null store): Total 12, buggy 10, pruned
  2.  MODE=2 (abort): Total 17, buggy 15, pruned 1, and 4 reports "[BUG] Segmentation fault at 0x7a7a...."
  in a program that only aborts (the trace shows a jump to a garbage address:
  `LD_LIBRARY_PATH=<tree> C11TESTER=-G ./g1m2.exe 2>&1 | grep -c "BUG\] Segm"` -> 4).
  expected: 3 buggy graphs and no segmentation fault in all three.  (-g, which stops at the first bug, is
  fine.)  Cause not established; see suspicions.

6 randomized execution: atomics of different widths on the same bytes lose synchronization: false data races, also
  between two atomic accesses.
  execution.cc:592-637 (check_access_width forgets the write history and clears the atomic flag,
  :635, so the next access reads a converted plain store: no hb from the release store, and the race
  detector sees a plain write).  Thread A: `data = 42; store_release(&flag64, 1)`; main waits with
  acquire loads of the low 32 bits of flag64 (as futex users do), then reads data.
  Repro $R/w1.c: `RAW=1 N=400 $R/b.sh w1.c "-x 200"`
  observed: "Data race detected @ address ...071: write in thread 2 / read in thread 1" (a byte of the
  atomic itself, atomic store vs atomic load) and "@ ...078" (data).  `EXTRA=-DSAME SUF=s` (64-bit loads):
  no race.  expected: no race.  Round-3's own randrt/w1.c ($R/r3/fz_w1.c, atomics only) now prints 3
  such races too.

7 randomized execution: a narrow atomic store concurrent with a wider RMW on the same word is lost.
  execution.cc:592 / :1300 (check_access_width + write_plain_value).  B: `store(&u.b[7], 0x5a);
  assert(load(&u.b[7]) == 0x5a)` in a loop; C: `fetch_add(&u.q, 1)` in a loop (u.q is the 64-bit word that
  contains b[7]; nothing ever writes another value to byte 7).
  Repro $R/w5.c: `RAW=1 N=100000 $R/b.sh w5.c "-x 3000" | grep -a "BUG i\|buggy\|Total" | sort | uniq -c`
  observed: "BUG i=0 read 0" etc., 438 buggy of 3000.  expected: 0.  Not with 64-bit loads only in C
  ($R/w6.c: 0 of 3000), so it is the wide RMW's write that wipes the byte.  Also $R/w3.c (three threads,
  13 of 300).  Sequential mixed-width sequences give right values ($R/w2.c: 300 of 300 clean).

8 randomized execution: a yield loop that reads an atomic and is bounded by a deadline (or a counter) is reported as a
  livelock (round-3 finding 6 fixed only for loops with no atomic read).
  pthread.cc:91 (looked && still -> check_lone_spin), execution.cc:462 (LONE_SPIN_LIMIT 10000 yields,
  i.e. about 40 ms of virtual time).  main holds the mutex the other thread needs and spins
  `while (!atomic_load(&flag) && now() < deadline) sched_yield();` for 50 ms, then unlocks.
  Repro $R/y1.c: `$R/b.sh y1.c "-x 20"`
  observed: "Livelock: sched_yield loop", "[BUG] Deadlock detected (livelock: the only thread that can run
  spins without effect)" in every execution.  `EXTRA=-DMS=2 SUF=2`: 20 bug-free.  expected: no bug.

## Minor

9 both modes: an atomic store to read-only memory aborts the whole run instead of being a bug of the
  execution (regression of this round).  execution.cc:1300: the model now does the store
  (write_plain_value), PROBE only reads, so the fault is inside the model.
  Repro $R/ro.c: `RAW=1 N=200 $R/b.sh ro.c "-x 3" "-g"`
  observed: "Segmentation fault at ..." in ModelExecution::check_current_action, "C11Tester: execution
  process ... exited with status 139; run aborted", exit 139, no summary.  wt-review3 (`SUF=r3 $R/b3.sh`):
  3 x "[BUG] Segmentation fault at ...", "Number of buggy executions: 3".

10 randomized execution: a wait whose deadline is "forever" (tv_sec = INT64_MAX) and that nothing can end times out
  instead of being a deadlock; inside a predicate loop the execution never ends and memory runs out.
  schedule/execution: the clock jumps to the saturated deadline (common.h MODEL_NS_MAX), after which
  every wait has expired.
  Repro $R/f3.c: `$R/b.sh f3.c "-x 1"` -> "complete, bug-free executions: 1" (the real program hangs).
  Repro $R/f2.c (`while (!ready) pthread_cond_timedwait(&c, &m, &forever)`): `TMO=20 $R/b.sh f2.c "-x 2"`
  -> repeated "Segmentation fault at 0x8" after 8 s at the 8 GB limit, exit 139 (`-DSEM`: same in
  add_action_to_lists).  expected: deadlock reported.

11 -g: a timed wait with a "forever" deadline can still time out, so test/regress/random-deadline-forever.c
  (clean under -x) is a bug under -g.  Follows from "-g makes no timing assumptions"; for INT64_MAX it is
  a false bug.  Repro $R/fdf.c (a copy): `$R/b.sh fdf.c "-g"` -> "BUG: cond timed out", buggy 1.

12 -g statistics disagree when every execution is blocked: finding 2's run prints "Number of complete,
  bug-free executions: 19" next to "TruSt: complete executions: 0, blocked 58, pruned 23"
  (`EXTRA=-DBUG $R/b.sh a2.c "-g"`).

## Unconfirmed suspicions (not reproduced)
- Finding 5's cause: the handler never returns from the alternate signal stack / the thread parked in the
  handler is replayed differently; assert-based parking is right, so it is specific to handle_crash.
- Finding 7's mechanism: probably the narrow store runs between the read and the write part of the wide
  RMW (the forgotten history hides the conflict) and the RMW's write_plain_value then stores the stale
  byte.  $R/w4.c (one byte store against five fetch_adds, checked after join) did not fail in 5000 runs.
- pthread.cc:721: pthread_cond_timedwait on a condition variable not yet in the map calls
  pthread_cond_init (init = true: `*seqp = 0`, reset shadow, maybe a modelled store) where every other
  first use calls cond_init(..., false) (commits bb8691e/43ba873 moved them).  Only matters for a word
  with a previous life at that address; no failing program found.
- -g after a timeout of a "forever" wait: timePasses(MODEL_NS_MAX) puts the thread's clock (and, through
  the Lamport clock, every thread that synchronizes with it) at INT64_MAX ns; later
  `(int64_t)t - (int64_t)model_now_ns(clk)` in monotonic_deadline (pthread.cc:33) and sysfutex.cc can
  overflow.  -g does not schedule by deadlines, so no visible effect found.
- sysfutex.cc:268: trust_wake still stores `*w = nv` after the RMW (harmless leftover of the trailing-store
  removal; pipe.cc keeps its own stores because its RMW reads are unsized, access size 0, which
  write_plain_value ignores).
