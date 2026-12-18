# Gate review 5, runtime (wt-gate5 @ 8c7ba08, diff 62dd0cf..8c7ba08), 2026-12-10

S = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate5
Build+run: `$S/b.sh file.c "<opts>"...` (EXTRA=-D..., SUF=<exe suffix>, TMO=secs, RAW=1 N=lines for
unfiltered output). It builds with clang-21 -O1 -g, plugin lib-next/libCDSPass.so, -lmodel of wt-gate5,
and runs under `ulimit -v 8000000` and `timeout -s KILL`. Old-tree comparisons use
review4/timed/b.sh (wt-review4 @ 62dd0cf). Tree not modified.

## Verdict per finding

round4-prim
- 1 writev eventfd in -g: **fixed** (f1.c: -g 1 complete + 1 blocked, no bug; -x 50 clean; also split iovecs).
- 2 escaped channel, poll/read nothing can end: **fixed** (f4.c -x 2: "Deadlock detected" x2, instant;
  f2.c -DPRE -DDEAD: deadlock reported). A forked writer (f5.c R=0/1) still works. epoll_wait on such a
  channel now waits in the kernel when alone (no memory growth; the finding allowed this).
- 3 poll/select race takes the pipe out of the model: **fixed** (f3.c -x 300: 300/300 deadlock, no crash;
  select version $S/new/f3sel.c: 300/300; NW=2 clean in both modes).
- 4 epoll registration of a dup'd-then-closed fd: **fixed** (e1.c: -g and -x 20 clean).
- 5 rwlock_init cost: **fixed** (rwp.c INIT NL=32/128/256: 0.2 s each, same counts as static init).
- 6 cond_timedwait first use: **fixed** (one-word change; c1.c counts unchanged).
- 7 dead reader's rwlock word handed down: **fixed** (rw1.c V=0 now reported in -g and -x; V=1..4 clean).

round4-timed
- 1 re-store loop blocked for good: **partly**. The BUG variant is found at once (-g buggy 1), but the
  same program without the assertion no longer finishes in -g (Major B).
- 2 mutex-protected plain counter: **partly**. Fixed for globals, heap and main's stack, not when the
  shared state is on another model thread's stack (Major A).
- 3 more than 16 sites/locations: **fixed** (k1 NS=17/40, k2 NM=17/40 finish in 0.03 s; the LOST variants
  end in the cut-off warning, the documented trade-off).
- 4 grace period of 50 polls: **fixed** (b1.c: -g complete 3, blocked 1, no bug).
- 5 -G with crashing threads: **fixed** (g1.c MODE=0/1/2: 5 executions, 3 buggy, no stray segfaults).
- 6 mixed-width sync: **fixed** (w1.c -x 200, fz_w1.c -x 300: no race).
- 7 narrow store vs wide RMW: **fixed** (w5.c -x 3000: 0 buggy; w3 -x 300: 0; also my wide fetch_add vs
  narrow fetch_add/CAS on the halves, $S/new/mw.c -x 2000: no lost update).
- 8 yield loop bounded by a deadline: **fixed** (y1.c MS=50/1000/5000: clean). It added a regression
  (Minor C).
- 9 atomic store to read-only memory: **fixed** (ro.c: reported per execution in both modes).
- 10, 11 "forever" deadlines: **fixed** (f3.c, f2.c, f2.c -DSEM: deadlock in both modes; deadline-forever-g
  passes). Note: the old copy fdf.c (which unlocks main's mutex from another thread) is now a deadlock
  under -x. That is because of the non-owner unlock. The regress test was rewritten without it. Not a
  finding.
- 12 statistics: **fixed** for the reported case (a2.c -DBUG: "0 (blocked: 6)" matches the TruSt counts).
  For a different case, see Minor D.

Branch interaction: no conflict found. The fd waits (prim), the lone-spin/yield rule (randomized execution) and
resumable_timeout/notePlainStore (timed) touch disjoint paths. I ran fd tests in both modes after the
merge (k1.c mixed poll set with a writer in usleep/cond_timedwait/sem_timedwait; k2.c a channel escaped
by dprintf, then woken by write/dprintf/writev/close, both read- and poll-waits): all clean in -x 30
and -g.

## Major

A. -g: a plain counter on another thread's stack is still taken for no effect, so finding 2 remains.
   trust.cc:1290-1292 (notePlainStore treats every address from the current frame up to +64 MB as
   "the thread's own stack"). Model threads' stacks are 1 MB Thread_malloc blocks next to each other
   (config.h:45, threads.cc:46), so another thread's stack falls inside that window.
   Scenario: worker W keeps `struct { pthread_mutex_t m; int counter; } s` as a local and creates producer
   P with &s. P does `for (i<5) { lock; s->counter++; unlock; usleep; }`. W polls the counter under the
   lock with usleep, then joins P. The address is 8 MB above P's frame (printed by the repro).
   Repro: $S/new/st2.c
   `EXTRA=-DBUG SUF=b $S/b.sh $S/new/st2.c "-g" "-x 3"`
   observed -g: "TruSt: complete executions: 0, blocked 58, buggy 0", and the assertion is never
   reported. Without -DBUG: "complete 0 (blocked: 58)". -x 3: the assertion fires 3/3.
   expected: buggy 1 (as a2.c, with a global counter, now gives), and complete > 0 without -DBUG.
   The same shape with the struct on main's stack ($S/new/st.c) or on the heap ($S/new/hp.c) works.
   Fix idea: compare with the current Thread's own stack bounds (stack, STACK_SIZE), not a 64 MB window.

B. -g: a correct watchdog/heartbeat loop now takes forever; before, it took 0.16 s.
   trust.cc:1396-1415 (timeoutMayResume: the 8-resume cap is replaced by a run of up to
   TRUST_RESUME_EVENTS = 1000 events, or -b/10), trust.cc:1426-1427 (the doubling grant), and
   execution.cc prev_write (a re-store after another thread's write counts as an effect). Exploration
   cost grows quickly with how long the stuck loop may run.
   Scenario: the worker does `while (!stop) { alive = 1; usleep(1000); }`. main clears `alive = 0`,
   waits `while (!alive) usleep(1000)`, then sets stop and joins. This is a correct program (the
   "clear the flag and wait for the worker to set it again" watchdog). It is also the round-4 reproducer
   a1.c without -DBUG.
   Repro: $S/new/hb.c (V=3), and $S/timed/a1.c
   `EXTRA=-DV=3 SUF=3 TMO=100 $S/b.sh $S/new/hb.c "-g"` -> killed at 100 s, no summary.
   `EXTRA=-DNR=1 SUF=n1 TMO=60 $S/b.sh $S/timed/a1.c "-g"` -> killed at 60 s (NR=5, the original, too).
   Old tree (62dd0cf): hb V=3 gives 115 executions (57 complete, 58 blocked) in 0.16 s; a1 NR=1 gives the
   same counts in 0.16 s.
   Scaling (a1 NR=1, new tree): -b 500 gives 199 executions; -b 1000 gives 391 in 1.5 s; -b 2000 gives 775
   in 12.5 s; -b 4000 is over 100 s. At the default -b 100000 the effective limit is 1000 events per stuck
   run, past any of these. The cut-off warning is never reached in a usable time.
   expected: a result in about the old time. Without that, the program cannot be checked in -g. Variants
   that do not clear the flag first (hb V=0..2) are unaffected (4-19 executions, 0.02-0.03 s).

## Minor

C. Randomized execution: a lone yield livelock whose loop also reads the clock is no longer reported. The run grows
   until it hits the memory limit, and then the whole run aborts. This is a regression.
   pthread.cc:91-96 (any clock read since the last yield exempts the yield from check_lone_spin).
   Scenario: main holds mutex m and spins `while (!flag) { clock_gettime(...); if (5 s passed) warn once;
   sched_yield(); }`. The only other thread is blocked on m, so the flag never changes. The program
   really hangs.
   Repro: $S/new/y2.c
   `EXTRA=-DCK SUF=ck TMO=60 $S/b.sh $S/new/y2.c "-x 1"`
   observed: "Segmentation fault at 0x8" in ModelExecution::initialize_curr_action after 9 s, then
   "execution process ... exited with status 139; run aborted", exit 139.
   expected (and the old tree, `bash review4/timed/b.sh y2.c "-x 2"` with -DCK): "Livelock: sched_yield
   loop", "[BUG] Deadlock detected (livelock ...)" in 0.03 s. Without the clock read (no -DCK), the new
   tree still reports it.

D. -g statistics: an execution whose bug comes after a retry loop was cut off counts as blocked. It is
   printed next to "Number of buggy executions: 1". trust.cc:1414 (cutoff = true) with trust.cc:2003
   (bounded || cutoff turns TEXEC_BUGGY into BLOCKED).
   Repro: $S/new/cut.c (A sleep-polls a flag nobody sets; B gives up a bounded poll and asserts)
   `EXTRA=-DNB=10 SUF=10 RAW=1 N=4000 $S/b.sh $S/new/cut.c "-g"`
   observed: the assertion is reported, with "Number of buggy executions: 1", "TruSt: blocked executions:
   1", "TruSt: buggy executions: 0". expected: TruSt buggy 1. The verdict is right; only the counts
   disagree.

## Unconfirmed
- B's cause between the two changes (no resume cap vs prev_write making the first re-store effective)
  was not isolated, because I did not rebuild the tree. Both are needed to reach the long runs.
- notePlainStore reads the memory at check time (plain_value). A location another thread changes back
  and forth can make an iteration look effective, which only costs resumes. I found no false verdict.
- I did not check the -g replay behaviour of poll/select on mixed sets (the round-4 suspicion still
  stands).

## Coordinator triage (2026-12-10)
- A: MAJOR, confirmed by rerun (st2 -DBUG: -g 0 complete / 58 blocked / 0 buggy; -x 3 hits the assert). Shared state on a thread's stack passed to other threads is common.
- B: MAJOR, confirmed by rerun (hb.c -DV=3 -g killed at 60 s). Watchdog/heartbeat loops are common; a regression from the uncapped resumes.
- C: minor; fix only if cheap (keep the clock exemption from turning a real livelock into unbounded memory growth, e.g. a much higher bound still reports "possible livelock").
- D: minor, cheap (counter consistency).
All four to the fix5-timed owner.
