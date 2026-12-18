# Gate 43: minors batch A (`git diff b61bcc2..minors-a`, wt-minors-a)

Verdict: **not ready to merge as is: 4 majors.** Two of them are regressions this diff introduces: M1 (scripts recorded
with `--window-at` do not replay) and M2 (a write to stderr in a file now voids the claim). The other two leave gaps in
the classes of bug this diff says it closes: M3 (rwlock deadlocks under stops) and M4 (a timed-out `sem_timedwait`
still synchronizes). Each has a cheap fix. The loss record also misses some paths (M5, a borderline major).

Reproducers are in `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate43/`. That
folder is deleted at the end of this gate, so every reproducer's source is also quoted below. Build each with the
plugin and `-I test/trust/shim -include genmc.h`, as run.sh does.

## Test results (new build, CDSPASS=lib-next/libCDSPass.so)
- run.sh (full, 5 shards): **1536 passed, 0 failed** (logs/gate43/reg/shard.*).
- fork-replay.sh (full): **49/49 ok**, no skips (logs/gate43/fr*.out).
- window-scripts.sh: 9/9 ok. Note: it uses only `--window N`, never `--window-at`, so it cannot see M1.
- scene-store.py: ok (33 checks). store-verdicts.py: ok (40 checks).
- The 70 corpus cases that were empty or timed out on lib-next were re-run on both builds, with `-g` at 400 s and
  randomized execution at 200 s: see "Corpus re-run" at the end.

## Majors

### M1 (regression, commit b5006f2): scripts recorded with --window-at diverge on replay
With `--window-at`, every pthread call now unwinds natively. The unwinder's one-time initialization (a pthread_once)
then runs early, so the recorded execution has different pthread_once events. A replay has no `--window-at`, so it
does not unwind, and it diverges at the first pthread_once of a thread exit. This hits:
- window-execution scripts;
- randomized execution scripts recorded in the same run, including the buggy prefix scripts the default recorder writes, even when
  the window never opens.

Scripts recorded by lib-next still replay on the new build, with matching hashes.

    cd <dir with test/regress/window-m-na-join.c built for the new lib as new.exe>
    C11TESTER="--seed 1 --window-at window-m-na-join.c:58 --record w%d.scr" ./new.exe
    C11TESTER="--replay w1.scr" ./new.exe
    # -> script w1.scr diverged at step 15 (line 26): no plain store of that value is a candidate
    #    (candidates: plain:0); the action: [2.3] load acquire ... at pthread_once
    C11TESTER="-x 5 --seed 4 --window-at nosuch.c:1 --record e%d.scr" ./new.exe
    C11TESTER="--replay e1.scr" ./new.exe     # diverges the same way (step 9)

Fix: write a script line or flag that says call positions were on (unwinding), and have `--replay` call
`scene_want_call_positions()` when it sees it. Do not initialize the unwinder eagerly in every run: that would break
old scripts. Add a `--window-at` case to window-scripts.sh.

Side effects of this commit, not blockers:
- Cost: a mutex loop (1200 pthread calls per execution, `-x 2000`) with a `--window-at` line that never matches goes
  from 4.3 s to 6.5 s, and RSS from 28 MB to 74 MB (lib-next 4.3 s). Perf backlog.
- The randomized execution schedule for a given seed with `--window-at` changed (the prefix has 1 step more or fewer). The window
  opens at a different step than on older builds, as window-m-na-join shows.

### M2 (regression, commit 9731ee6): a write to stderr, or any log file, voids every window claim
`nest_check_writes` used to print only a warning. It now notes LOSS_FILE whenever a watched descriptor changed. When
stderr is a regular file (`2>err.log`, which agents and harnesses commonly use), a program that writes anything to
stderr makes every later window execution "lost". The window then says NOT verified exhaustive, and the session reply
says `"exhaustive":false`, though the program cannot read that file back. Under lib-next the same run warns and says
exhaustive. The kept-state path (`kept_written_fd`, gate 22 m6) has the same root.

    // o1.c: two threads, each does 2 relaxed fetch_adds on x, then printf and fprintf(stderr, "e\n")
    C11TESTER="--seed 1 --window 1" ./o1 > out.txt 2> err.txt
    # out.txt: window: NOT verified exhaustive (window executions lost or explored in part: 25 that began with a
    #          file an earlier execution wrote ... (the first: descriptor 2, written by a window execution))
    # session (step 1 / window / explore), same redirection: "exhaustive":false
    # lib-next, or with 2>&1: "window: exhaustive"

Fix: count only descriptors the program can read (O_RDWR). Leave out write-only and append-only descriptors, and the
standard streams the run started with (they are already "inherited" in pipe.cc). Keep the warning for all of them.

### M3 (incomplete fix of promoted major 1, commit 9b5c724): rwlock deadlocks under stops are "stalled", not bugs
`scene_wait_of` classes only `is_lock`/`is_trylock` as WAIT_MUTEX. An rwlock wait is an ATOMIC_AWAIT, so it is
WAIT_OTHER. A writer-writer ABBA on two rwlocks between threads that never reach a stop is therefore counted
**stalled**, with 0 buggy and the claim "exhaustive for every thread ...". It is the same bug as
session-stops-deadlock.c with rwlocks, and no stopped thread can release another thread's write lock. Plain `-g` on
the program reports "Deadlock detected".

    // r1.c: t0 { store x=1; store x=2 /* line 9 */ }  t1 { wrlock a; wrlock b; unlock b; unlock a }
    //       t2 { wrlock b; wrlock a; unlock a; unlock b }   main creates t0,t1,t2 and joins them
    session: seed 0x1 / step 1 / window at=r1.c:9 / explore
    # -> "complete":2,"blocked":11,"pruned":3,"buggy":0,"stalled":3,"exhaustive":true,
    #    "claim":"exhaustive ... (3 of 19 window executions stalled ...; they may need main/t0...: move or drop the
    #    stop ..., or it is a deadlock among the running threads)"
    C11TESTER=-g ./r1   # -> [BUG] Deadlock detected

Fix: in `scene_wait_of`, class an rwlock wait (ATOMIC_AWAIT at `pthread_rwlock_*`) as WAIT_MUTEX, with
`wait_reason`'s holder, so the cycle check and the stops' "done" propagation see it. This also affects `threads=`
windows (an older gap). A mixed mutex/rwlock cycle needs the same fix.

### M4 (incomplete fix of promoted major 2, commit d94f8ae): a sem_timedwait that times out still synchronizes
glibc's timed wait reads the count relaxed (`__new_sem_wait_fast`, then the slow path's relaxed load and the futex
wait). Only a successful CAS acquires. POSIX leaves synchronization unspecified when such a call fails. That is the
same reasoning the commit applies to a failed trywait, but timed-wait polls were left synchronizing ("polls are
unchanged"). The race below is missed by both `-g` and randomized execution:

    // l5.c: sem_init(&s,0,1); T1 { d = 1; sem_wait(&s); }
    //       T2 { struct timespec ts = {0,0}; if (sem_timedwait(&s,&ts) != 0) r = d; else sem_post(&s); }
    C11TESTER="-g -v1" ./l5      # OUT r=0, OUT r=1; buggy 0; no race
    C11TESTER="-x 2000 -s 3" ./l5   # 996 runs with r=1; no race

Fix: in `sem_wait_until`, mark every poll and pass `nosync` when the poll reads a count of 0. The one that succeeds
still synchronizes.

### M5 (borderline major, commit 9731ee6's "every lossy path"): prunes that lose executions are not noted
These prunes still do not call `noteLoss`:
- `replay mismatch` (trust.cc:834);
- `replay cannot make progress` (trust.cc:788);
- `a futex queue of more than 62 waiters` (execution.cc:2208, whose own message says "pruned (not explored)");
- `a futex requeue's moved waiter is unknown (internal)` (execution.cc:2159);
- the two pick replay mismatches (execution.cc:1811, 2235).

A program that is not deterministic loses executions and still says exhaustive:

    // nd.c: two threads: r = syscall(SYS_getpid); fetch_add x; if (r & 1) store y else load y; fetch_add x
    C11TESTER="--seed 1 --window 1" ./nd
    # -> TruSt: replay mismatch at thread 2 event 3: expected R, got W (program not deterministic?)  (x2)
    #    window: 3 window executions (complete 1, blocked 0, pruned 2, buggy 0) / window: exhaustive

Fix: one `noteLoss(LOSS_REPLAY or LOSS_INTERNAL, ...)` at each of those prune sites (`trust->noteLoss` from
execution.cc).

## Minors (one line each)
- m1: In window 2 of session-msqueue, every execution is now `blocked` (`complete 0, blocked 4`) and the claim still
  says "exhaustive". T3's spin iteration began in the prefix, so the spin-assume blocks it and the window never
  explores T3 past it. This is documented (windows.md: Spin loops, "a stale prefix read there blocks it"), and before
  this diff the same executions were mislabelled `complete`. The claim should still warn when no execution is
  complete ("nothing reached its end", as for stalls). The 20 + 4 blocked executions really are not complete: each
  has a producer in a retry iteration that a prefix read made fail.
- m2: A real deadlock among running threads through a semaphore, condvar or futex is reported `stalled` whenever some
  thread is at a stop, because the stall guesses every stopped thread (r4.c: t1 holds m and sem_waits; t2 locks m
  before it posts; t0 stopped). The claim's "or it is a deadlock among the running threads" says this; it is a
  constraint, see C1.
- m3: For a stopped execution, `explain`/`trace` on a stalled window execution say `"outcome":"blocked"` while
  `outcomes` says `"stalled"`.
- m4: A stops deadlock's bug text differs between the window (`Deadlock detected (the window's threads wait for each
  other: ...)`) and `continue`/`explain` of the same execution (`Deadlock detected (thread 4)`). An agent that matches
  bug strings across replies sees two bugs.
- m5: The stall note names the thread differently in two replies: explore's claim says
  "they may need main/t0@r1.c:31#0", the outcomes reply's claim says "they may need thread 2".
- m6: d94f8ae doubles the pruned executions of the semaphore SB litmus tests (sem-sb 2→4, a 4-thread getvalue IRIW
  52→76). Perf backlog.
- m7: The model still synchronizes sem post→post and wait→wait (each chain operation merges the previous one's clock).
  In glibc a post is release-only and a wait acquire-only, so the model's basis (POSIX for posts and waits, glibc for
  getvalue and trywait) is mixed. A doc line should say so.
- m8: sem_getvalue as a chain RMW always reads the latest count. glibc's relaxed load can read a stale one: the IRIW
  outcome 1010 over two semaphores is allowed by glibc and never produced, by -g or randomized execution. This is more
  conservative, not less, but worth a doc line.
- m9: A loss noted in an execution process that dies before `claim_loss_flush` is dropped, but such a death (e.g.
  SIGKILL) aborts the whole run ("run aborted"), so no claim is printed. No action needed.

## Constraints (by design; document, do not fix)
- C1: Under stops, a wait that only a stopped thread could end, through a semaphore, condvar, futex or spin, is a
  guess. The tool cannot tell a lost wake-up among the running threads from a thread waiting on a stopped one, so
  both are counted `stalled`, not bugs. Mutex and join cycles (and, after M3, rwlock cycles) are decided exactly.
- C2: A thread that waits for a mutex held by a stopped thread is "done", even if the stopped thread would later wait
  for it: an ABBA that crosses a stop is beyond the window's horizon.

## Checked and fine
- Stops: mutex and join cycles among running threads are found before the "done" propagation (r1 with mutexes, and
  session-stops-deadlock). A thread waiting on a stopped thread through a condvar, semaphore or spin is stalled, and
  a stopped poster is named in `needs` (r2.c, r3.c). Joins on stopped threads propagate. A mutex probe that read a
  stale write is blocked. I found no non-bug classed as a deadlock: the final `deadlock && anyIdle` rule fires only
  when every waiting thread is in a mutex or join wait on a thread that is neither stopped nor done (e.g. one that
  exited holding the mutex).
- `continue` from a stalled group replays without divergence, and the stopped thread is ready. `explain` of a stops
  deadlock gives the right two-mutex summary.
- Semaphores: on the 9 semaphore litmus/regress programs plus 4 new ones, the outcome sets of `-g` and randomized execution
  (2000-3000 runs) agree, and are the same as on lib-next except where the races are now found
  (sem-getvalue-race, sem-trywait-fail-race, and a getvalue-guarded race in l2/l3). sem-peek-relseq has no race:
  the release clock carried through a getvalue works. A failed trywait between a post and a wait (l4) has the same
  outcome set on both builds.
- Loss record: `-b` and loop-bound cut-offs, SC give-ups, lost replays, prefix losses, internal errors and pipe or
  eventfd copy failures are noted. The cut-off before a thread's exit is now blocked (ab6858b). Copied descriptors
  keep O_APPEND/O_ASYNC (f218c10). Standard streams that are pipes or sockets the run started with (stdin a pipe or a
  socketpair) do not refuse or void a window.

## Corpus re-run (the 70 that were empty or timed out on lib-next; both builds; logs/gate43/corp/res)
Each case ran on both builds, with `-g` up to 400 s and randomized execution up to 200 s. Summaries were compared on the TruSt
counts, bug, race and deadlock lines, OUT lines and the exit status. **0 DIFF.**
- 38 are empty on both builds: programs with no threads (memcpy, memset, malloc, inliner, free-null and the like), so
  C11Tester prints nothing.
- 14 now finish on both builds within the longer timeout, with identical results (big0*, big2*, barrier50,
  triangular-10, fib_bench10, and others). Times are within about 5%, at worst 117 s against 104 s.
- 18 still time out at 400 s on both builds (big1*, fib_bench0/1, assume-exp, spin-2cas-join2, active-parent,
  join-chain-cut, ...). Their outputs match only because both are cut off, so this is weak evidence.
