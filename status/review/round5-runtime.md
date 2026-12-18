# Review round 5, runtime (wt-next @ 109e8bb), 2026-12-10

S = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review5-rt
Build+run: `$S/b.sh file "<opts>"...` (gate5's b.sh pointed at wt-next: clang-21 -O1 -g, plugin
lib-next/libCDSPass.so, -lmodel of wt-next, `ulimit -v 8000000`, `timeout -s KILL`; EXTRA=-D..., SUF=exe
suffix, TMO=secs, RAW=1 N=lines for unfiltered output). Tree not modified.

Baseline: test/regress/run.sh with lib-next's plugin: 418 passed, 0 failed. Gate-5 findings A-D all
behave as fixed (st2 -DBUG: buggy 1; hb V=3 and a1 NR=1: 0.1 s with the cut-off warning; y2 -DCK -x 1:
livelock reported in 0.13 s; cut NB=10: TruSt buggy 1).

Summary: 4 major, 3 minor.

## Major

1. Both modes: a mutex statically initialized as recursive or error-checking is treated as a normal
   mutex, so `std::recursive_mutex` deadlocks on its first re-lock (false deadlock).
   pthread.cc:136-149 (mutex_init). On first use of a mutex not in the map, pthread_mutex_lock /
   trylock / unlock / timedlock / cond_wait call `mutex_init(p_mutex, NULL, false)`, which takes
   PTHREAD_MUTEX_DEFAULT. It ignores the kind that PTHREAD_RECURSIVE_MUTEX_INITIALIZER_NP and
   PTHREAD_ERRORCHECK_MUTEX_INITIALIZER_NP put in the object (`__data.__kind`). libstdc++'s
   std::recursive_mutex and std::recursive_timed_mutex use the recursive static initializer, with no
   pthread_mutex_init call. pthread_mutexattr_settype + pthread_mutex_init works.
   Repro: $S/mx/rmx.cc (std::recursive_mutex, each thread takes it twice through lock_guard; natively
   prints "OUT ok")
   `SUF=x RAW=1 N=400 $S/b.sh $S/mx/rmx.cc "-x 3" "-g"`
   ```
   == [-x 3]   [BUG] Deadlock detected (thread 1) ... Number of buggy executions: 3, Total executions: 3
   == [-g]     [BUG] Deadlock detected (every thread is blocked, ...)  TruSt: complete executions: 0, buggy 1
   ```
   Also: $S/mx/rec.c: `EXTRA=-DSTATIC SUF=s $S/b.sh $S/mx/rec.c "-x 3" "-g"` gives a deadlock in both
   modes, while the pthread_mutex_init version (`SUF=d`, no -DSTATIC) is clean (-g: 2 complete).
   Error-checking: $S/mx/mx.c with V=1 (PTHREAD_ERRORCHECK_MUTEX_INITIALIZER_NP, relock expects EDEADLK):
   `EXTRA=-DV=1 SUF=1 $S/b.sh $S/mx/mx.c "-g"` gives "[BUG] Deadlock detected", complete 0, buggy 1.
   Fix: when !init, take the type from the static object's kind (glibc: `p_mutex->__data.__kind & 3`).

2. Both modes: pthread_spin_lock is not modelled. Randomized execution hangs, and -g reports a false data race.
   No interposer exists for pthread_spin_init/lock/trylock/unlock (grep finds none), so glibc's
   uninstrumented atomics run. In randomized execution, a thread that waits for a spinlock held by a switched-out
   model thread spins natively forever. In -g, the lock gives no happens-before, so the protected
   accesses race.
   Repro: $S/mx/spin.c (two threads, counter++ under pthread_spin_lock, usleep(1) inside) and
   $S/mx/spin2.c (the same with an atomic fetch_add in place of usleep).
   `SUF=x $S/b.sh $S/mx/spin.c "-x 20" "-g"`: both killed at the 30 s timeout (exit 124), no output.
   `SUF=x RAW=1 N=400 $S/b.sh $S/mx/spin2.c "-x 20" "-g"`: -x is killed at 30 s; -g gives
   "[BUG] Data race @ ... (write in thread 1 / write in thread 2)", buggy 1. Natively both print "OUT ok".
   This is the same failure as "a thread spinning natively on memory the model cannot see", but here the
   spinning comes from a standard POSIX lock API, not from the program's own code. Model it like a mutex
   (a cas loop on the word), or at least document it.

3. Both modes (documented gap): a write that does not fit in the pipe blocks the whole tool in the
   kernel. A producer thread that writes more than 64 KiB ahead of its consumer thread hangs the run.
   pipe.cc:501-508 (chan_write calls real_write with no capacity check). pipe.cc:66-67 lists "blocking
   writes to a full pipe" as not covered, so this may be triaged as a limitation. I report it because
   the pattern (a fast producer and a slow consumer on a pipe between threads) is ordinary, and the
   result is a silent hang, not a message.
   Repro: $S/fd/fd3.c (writer thread writes NB blocks of 4 KiB; main does usleep(1000) and then reads
   until EOF; native: "OUT ok")
   `EXTRA=-DNB=32 SUF=n32 TMO=30 $S/b.sh $S/fd/fd3.c "-x 5"`: exit=124 after 30 s. While it hangs,
   ps shows the execution process in `anon_pipe_write` at 0% CPU.
   `EXTRA=-DNB=16 SUF=n16 ...`: (exactly 64 KiB) finishes in 0.02 s. `EXTRA=-DNB=17 ... "-g" "-x 5"`:
   both killed at 30 s. A single 65537-byte write does the same: `EXTRA="-DV=2 -DBIG=65537"
   $S/b.sh $S/fd/fd1.c "-g" "-x 3"` gives exit 124 in both, and BIG=65536 is clean (-g 33 complete).
   Fix idea: for a modelled pipe, write at most the free space (FIONREAD vs F_GETPIPE_SZ) and, for the
   rest, wait the model's way (as a read waits for data) before writing more.

4. Both modes: compare_exchange_weak never fails spuriously, so a missed assertion and, in -g,
   execution counts that differ from GenMC.
   cmodelint.cc:248 (`#define _ATOMIC_CMPSWP_WEAK_ _ATOMIC_CMPSWP_`): weak is strong. C11 allows a weak
   CAS to fail spuriously, and GenMC explores that ("Weak CAS ... could not be strengthened"). A
   program that assumes a weak CAS outside a retry loop succeeds is wrong, and the bug is never
   reported.
   Repro: $S/wk/wcas.c (t1: `ok = cas_weak(&x, &e=0, 1); assert(ok)`; t2 only loads x)
   `genmc -rc11 -- $S/wk/wcas.c`: "Assertion violation: ok", "Verification unsuccesful".
   `SUF=x $S/b.sh $S/wk/wcas.c "-g" "-x 1000"`: -g complete 2, buggy 0; -x 1000: 0 buggy.
   Counts: in my random batch ($S/gen/a, 200 programs from $S/gen/gen5.py, $S/gen/a.out) all 11 DIFFs
   contain a weak CAS. For example, g551_050.c gives "genmc rf-classes=4 (no spin-assume: 4) c11=3", and
   the same file with strong CAS ($S/wk/s50.c) is OK (3). With weak replaced by strong (batch b, 300
   programs), none differ. This is C11Tester's original behaviour, not a regression. It is still a
   wrong count under -g against GenMC. compare.py does not mention it. Either model the failure as one
   more read-from choice of a weak CAS (-g), or a random failure (randomized execution), or document weak = strong
   and make compare.py strengthen weak CASes.

## Minor

5. Randomized execution: an execution that never ends and keeps writing (an infinite loop with effects) runs until the
   8 GB limit. It then segfaults inside the model and aborts the whole run with no summary. Bugs found
   in earlier executions were printed; the rest of -x is lost, and "Segmentation fault" in
   add_action_to_lists is misleading. This is the same family as gate-5 C (triaged minor), on a loop
   that writes, where check_lone_spin cannot apply.
   Repro: $S/p/pool.c -DBUG_IF (a thread pool whose worker waits with `if` instead of `while`; after a
   stolen wakeup, head passes tail and the worker loops forever doing done++).
   `EXTRA=-DBUG_IF SUF=-DBUG_IF TMO=100 $S/b.sh $S/p/pool.c "-x 200"` (or
   `LD_LIBRARY_PATH=wt-next C11TESTER="-x 200" ./poolif.exe`): after 38 s, "Segmentation fault" with
   stack `add_action_to_lists <- check_current_action <- ... pthread_mutex_unlock`, then
   "C11Tester: execution process ... exited with status 139; run aborted", exit 139. -g handles it
   (event bound, "INCOMPLETE" warning, race found). Suggest an execution-length bound in randomized execution too,
   with a "non-terminating execution?" message.

6. -g: rarely, a false "Deadlock detected" with a forked writer process. pipe.cc / model.cc:393.
   main forks a child that writes one byte to a pipe; thread A blocking-reads it and sets a flag; main
   spins on the flag. The doc and fd-fork-eventfd-hb.c say cross-process I/O under -g gives blocked or
   pruned executions, "not bugs". Most runs give "complete 0, blocked 1". In my first runs, 3 of about
   40 instead printed "[BUG] Deadlock detected" (the generic finish_execution message, buggy 1; the -v3
   graph shows main disabled at the spin with a pending action after the revisit "read #11 reads #5,
   maximal is #-1"). A later 60 runs gave 0 deadlocks, so it depends on timing.
   Repro: $S/fd/fk.c (`$S/b.sh $S/fd/fk.c`, then run `C11TESTER=-g ./fk.exe` repeatedly; saved
   output: $S/fd/fkg7.out, $S/fd/fv.out).

7. test/trust/compare.py never checks assertion verdicts. GenMC v0.20 reports an assertion failure as
   "Error: Safety violation!" / "Assertion violation", with a non-zero exit and no "Error detected".
   genmc_classes then returns "genmc failed", and the test is SKIPped. In $S/gen/a.out, 20 SKIPs: 18
   assertion programs and 1 race, all of which I checked by hand (C11Tester -g finds the same bug in
   each), plus 1 GenMC crash (g551_069.c, SIGILL). Agreement on bugs is untested by the harness. Fix:
   treat `Safety violation|Assertion violation|Non-atomic race` as error.

## Checked, not findings
- std::latch under -g reports a deadlock ($S/cx/latch.cc V=0). Cause: libstdc++'s wait protocol
  (atomic_wait.h: _M_enter_wait seq_cst fetch_add, then an acquire load of the counter; count_down does a
  release fetch_sub, then a seq_cst load of _M_wait, and skips the futex wake if it reads 0) is not
  RC11-correct. My C transcription $S/cx/lw.c is reported by GenMC too ("Assertion violation:
  !(sleeps && skipped)"). Hardware forbids it, but the model allows it. The verdict is correct for the
  model; it may surprise users of std::latch.
- std::barrier with two phases in -g ($S/cx/latch.cc V=1) does not finish in 60 s, and the thread pool
  $S/p/pool.c with NW=2 NJ=2 does not finish in 40 s (NW=2 NJ=1: 1608 complete in 36 s). This is
  exploration size (__atomic_spin's 16 polls), not a wrong verdict. One barrier phase gives 270 complete in 0.7 s.
- GenMC parity on random programs (compare.py, -M genmc): batch b (300, relaxed/acq/rel/sc/fences/RMW,
  strong CAS) 266 OK + 34 SKIP (assertion programs; see 7); batch c (150, gensc.py sync mode:
  mutex/trylock/rwlock/sem) 150 OK; batch d (150, $S/gen/gensp.py: await loops and CAS spinlocks)
  150 OK.
- C++: std::shared_mutex, timed_mutex::try_lock_for, condition_variable_any, std::async, call_once,
  cv.wait_for loop, promise/future wait_for, counting_semaphore, jthread stop_token, atomic::wait:
  clean in -g and -x 50 ($S/cx/cx2.cc V=0..6, latch.cc V=2,4,5,7). A latch nobody completes: deadlock
  found in both modes (V=6).
- Pthreads ($S/mx/mx.c): once, barrier, timedlock, trylock+yield, ABBA (found), join cycle (found),
  normal-mutex self-relock (found). sem_timedwait(5 s) timing out under -g (V=7) is the documented
  "-g makes no timing assumptions".
- fds: EFD_SEMAPHORE reads, EOF after close, POLLHUP, partial reads ($S/fd/fd1.c V=0,1,3,4);
  epoll_wait/select/poll 10 ms tick loops on an eventfd ($S/fd/ep.c V=0..2); a forked writer with a
  joining reader ($S/fd/fk2.c): blocked or complete, never a bug.
- Sleeping producer (usleep, nanosleep, cond_timedwait, clock_nanosleep ABSTIME, sleep) with a plain or
  yield spinner ($S/lv/sp.c V=0..4): no false livelock in -x 20, clean in -g.
- Cross-thread malloc/free reuse ($S/rc/mal.c): no false race in -x 300 or -g.

## Triage (coordinator, 2026-12-10)
Rerun by me: 1 (rmx -x3: 3/3 deadlock; -g buggy 1), 2 (spin2 -g: false race), 4 (wcas -g: buggy 0) confirmed.
- 1 MAJOR: dispatched (fix6-rt).
- 2 MAJOR: dispatched (fix6-rt): model pthread_spin_* as a lock.
- 3 MAJOR: dispatched (fix6-rt): a local full-pipe write must block in the model, not in the kernel.
- 4 semantics question (spurious weak-CAS failure): asked the user before dispatch.
- 5 constraint: non-terminating randomized execution loop exhausting memory; the user bounds such runs. Won't fix now
  (a clean out-of-memory message would be nice-to-have).
- 6 minor: dispatched at low priority with fix6-rt.
- 7 minor: coordinator fixes compare.py.
