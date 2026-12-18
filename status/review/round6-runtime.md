# Review round 6, runtime (wt-next @ 458bfd9), 2026-12-10

S = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review6-rt
Build+run: `$S/b.sh file "<opts>"...` (round 5's b.sh: clang-21 -O1 -g, plugin lib-next/libCDSPass.so,
-lmodel of wt-next, `ulimit -v 8000000`, `timeout -s KILL`; EXTRA=-D..., SUF=exe suffix, TMO=secs).
I did not modify the tree.

Baseline: test/regress/run.sh with lib-next's plugin: 515 passed, 0 failed.

**Summary: 3 major, 1 minor.**

## Major

### 1. Both modes: `__libc_single_threaded` stays 1 after the program creates threads, so libstdc++'s shared_ptr reference counts are non-atomic. -g reports a false data race on ordinary shared_ptr use.

Natively, glibc clears the public `__libc_single_threaded` at the first pthread_create. Under the
model it still reads 1 after a `std::thread` has started, in both modes. libstdc++ uses
`__is_single_threaded()` (`__libc_single_threaded`) to choose between plain `+=` and `lock xadd` for
`_Sp_counted_base` use and weak counts. Header code checks it (`__exchange_and_add_dispatch`,
`__atomic_add_dispatch`), and so does libstdc++.so (e.g. `_Make_ready::_M_set` at 0xf08ac). Every
shared_ptr copy or release therefore becomes a plain read-modify-write. GCC 15's `_M_release`
and `use_count()` also read the same word with an atomic load, so -g's race detector reports the
mix as a race. In randomized execution the same race is printed, though not counted.
The cause is somewhere in thread or snapshot setup (pthread_create's
`if (__libc_single_threaded_internal)` probably sees an already-cleared internal flag, so the
external copy is never cleared). Suggested fix: store 0 to `__libc_single_threaded` when the model
creates the first program thread of an execution.

Repro: $S/cx/sp2.cc (main makes a shared_ptr; a thread gets a copy; both threads drop their copies
concurrently; native: "OUT ok").
```
$ SUF=x $S/b.sh $S/cx/sp2.cc "-x 20" "-g"
== [-x 20]  Number of buggy executions: 0 (but "Data race detected" printed in randomized execution for sp.cc V=1)
== [-g]
Data race detected @ address 00005AAB9CF34029:
  [BUG] Data race @ address 0x5aab9cf34029 (write in thread 1 / read in thread 2)
TruSt: complete executions: 0  TruSt: buggy executions: 1
```
The same program with `__libc_single_threaded = 0;` as the first statement of main
($S/cx/sp2w.cc) is clean: -g complete 4, buggy 0.
Flag value: $S/cx/sp.cc V=2 (`EXTRA=-DV=2 SUF=2`; `C11TESTER="-x 1 -v" ./sp2.exe`) prints
`OUT single=1` under the model in both -x and -g, and `OUT single=0` natively.
Other programs where -g reports the same false race (buggy 1): $S/cx/c2.cc V=3 (`weak_ptr::lock` in a
thread while main does `reset()`), V=4 (shared_ptr captured by value in two threads), $S/cx/sp.cc
V=1 (`use_count()` vs copy), and $S/cx/c1.cc V=7 (packaged_task run in a thread plus a shared_future:
`~packaged_task` calls `unique()`). With the flag cleared ($S/cx/c2w.cc), V=3 and V=4 are clean (30 and
62 complete).

### 2. Both modes: `std::call_once` / `pthread_once` whose callable throws gives a false deadlock

pthread.cc:995-1016 (`pthread_once`): the once word goes 0 → 1, then `init()` runs, then the word is set to 2.
If `init()` throws (C++ `call_once` with an exceptional callable: libstdc++ implements it with
`pthread_once`), the exception leaves the word at 1 ("running"). Every other caller, and a retry by
the same thread, then waits forever. glibc resets the word to 0 during unwinding and wakes the
waiters (`[thread.once.callonce]`: an exceptional execution lets the next call run the callable). The
`__cxa_guard_*` model next to it handles this (`__cxa_guard_abort` resets the state);
pthread_once does not.
Repro: $S/cx/once.cc (init throws on its first call; two threads retry `call_once` until it succeeds;
native: "OUT ok").
```
$ EXTRA=-DV=1 SUF=1 $S/b.sh $S/cx/once.cc "-x 30" "-g"
== [-x 30]   [BUG] Deadlock detected     Number of buggy executions: 1  (first execution, run stops)
== [-g]      [BUG] Deadlock detected (every thread is blocked, and each blocked thread's reads already see the latest writes)
             TruSt: complete executions: 0  TruSt: buggy executions: 1
```
Fix: catch the unwind around `init()` (catch (...) { store 0; prim_wake; throw; }; pthread.cc is
C++), as `__cxa_guard_abort` does.

### 3. -g vs GenMC: a seqlock reader loop with an acquire fence is not a spin loop, so -g never finishes where GenMC explores 2 executions

The standard seqlock reader (`do { s0 = load(seq, acq); d1 = load(rlx); d2 = load(rlx);
fence(acquire); s1 = load(seq, rlx); } while ((s0 & 1) || s0 != s1);`) contains only loads and a
fence. GenMC's spin-assume transforms it. CDSPass does not: the compiled module has no
`cds_spin_*` call. The doc (§4.5) admits only loads, side-effect-free instructions and atomic
writes, so the fence disqualifies the loop. Each extra iteration may re-read old values, so the number
of executions grows with the event bound -b, and exploration does not end. This difference is not
documented (§4.5 lists saver/spin-load and spin-cas5/8 only). Fix: treat fences as side-effect-free
in the spin analysis, as GenMC does. This is in the pass (c11tester-llvm), not the runtime.
Repro: $S/lf/sl1.c (writer: one seqlock update; reader: the loop above; assert d1 == d2) and
$S/lf/sl.c (two updates).
```
$ genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr --disable-ipr --disable-bam --disable-helper -- sl1.c
Number of complete executions explored: 2   Number of blocked executions seen: 8   (0.02 s)
  (sl.c: 3 complete, 31 blocked, 0.02 s)
$ SUF=x TMO=100 $S/b.sh $S/lf/sl1.c "-g"                 -> exit=124 (killed after 100 s)
$ ... "-g -M genmc -b 100"  -> complete 4958, cut off 2828 (INCOMPLETE), 8 s
$ ... "-g -M genmc -b 200"  -> complete 59638, cut off 13548 (INCOMPLETE), 82 s
```
Randomized execution is fine (`$S/lf/lf.c` V=0: -x 300 clean; with -DBUG=1, no release fence, the assertion is
found). Without the fence ($S/lf/sl2.c, which really is buggy) the loop is marked, and both tools
report the assertion at once.

## Minor

### 4. Both modes: `promise::set_value_at_thread_exit` (and `make_ready_at_thread_exit`) gives a false deadlock when the future is waited on before join

libstdc++ makes the state ready at thread exit in `_Make_ready::_S_run`, compiled into libstdc++.so:
an `xchg` on `_M_status` and a futex wake (objdump: `xchg %eax,(%rdi)` at 0xf0ad8). Neither is
instrumented, so the model never sees the store. The waiter's instrumented load keeps reading "not
ready". This is the TI-7 family (stores by uninstrumented code), but in a standard C++ API.
`notify_all_at_thread_exit` works, because it goes through intercepted pthread calls.
Repro: $S/cx/ate.cc (thread: `p.set_value_at_thread_exit(3)`; main: `f.get()` then join; native "OUT ok").
```
$ EXTRA=-DV=0 SUF=0 $S/b.sh $S/cx/ate.cc "-x 10" "-g"
== [-x 10]  [BUG] Deadlock detected  (every execution)
== [-g]     [BUG] Deadlock detected (every thread is blocked, ...)   buggy 1
```
V=1 (join first, then `get()`) is clean in both modes.

## Checked, not findings
- GenMC parity, compare.py -M genmc, generator $S/gen/gen6.py (weak/strong CAS retry loops, TAS locks
  around plain data, mutex sections, fetch_or/and/xor/sub, fences, await loops, lone CASes).
  Batch a ($S/gen/a, 150 programs, weak CASes kept): 107 OK, 40 SKIP (34 GenMC timeouts, 6 GenMC exits
  with no verdict), 3 DIFF (h61_021, h61_108, h61_115). Each DIFF disappears when the weak CASes are
  made strong ($S/gen/s/*s.c: OK). h61_021 differs only through its lone weak CAS ($S/gen/s/h21A.c vs
  h21B.c), so all three are the documented GenMC v0.20 weak-CAS loss (doc §4.6). Batch b ($S/gen/b, 150
  programs, all strong): 150 OK.
- Barrier counts match GenMC: pthread_barrier with 2 threads and 1 phase gives 16 (GenMC 16), 3x1 1296 (1296),
  and 2x2 384 (384) ($S/px/bar.c). 3x2 does not finish in 60 s (slowness only).
- Lock-free structures, both modes ($S/lf/lf.c): SPSC ring buffer, Treiber stack (weak CAS), and
  Michael-Scott queue are clean, and each has a seeded missing-release bug that -g finds (as a race or
  an assertion).
- C++ ($S/cx/c1.cc V=0..19, c2.cc, st.cc, pool1.cc, tl.cc): shared_timed_mutex and recursive_timed_mutex
  timed try-locks, barrier with a completion function, binary and counting semaphores (with
  try_acquire_for), atomic_flag wait, thread_local destructors, notify_all_at_thread_exit, async with
  the deferred and default policies, timed_mutex try_lock_until, atomic_ref, condition_variable_any with
  shared_lock and with a stop_token, stop_callback, and a thread pool with one task: all clean,
  apart from the cases below.
  - -g is slow (not a finding): stop_callback/jthread ($S/cx/st.cc V=2: 25672 executions in 60 s
    with the default -W 1, 2059 in 4.6 s with -W 0; libstdc++'s stop-state lock is a weak-CAS loop
    with yields), scoped_lock(m1,m2) against (m2,m1) (std::lock's trylock+yield loop), a jthread with a
    sleep loop that keeps writing, and a two-task thread pool.
  - Model-correct verdicts: a 3-thread `std::latch` deadlocks under -g (same libstdc++ wait
    protocol as round 5's latch). `atomic<int>::wait` after a release store with no SC deadlocks in
    -g ($S/cx/tl.cc V=1), for the same reason. `std::atomic<std::shared_ptr>` load vs store is reported
    as a race even with the flag of finding 1 cleared (c2w.cc V=0): libstdc++'s `load()` reads `_M_ptr`
    and then unlocks with `memory_order_relaxed`, so a later store's write does not happen after that read.
    That is a race in the C++ model. cv.wait_until(10 s) timing out under -g (c1.cc V=17) is the
    documented "no timing assumptions".
- Pthreads ($S/px/p.c V=0..11, rw.c, rm.c, ad.c): cond_clockwait, mutex_clocklock, sem_clockwait,
  rwlock_clockrd/wrlock, a key destructor publishing a flag, a detached thread with main calling pthread_exit, a
  3-thread barrier, an errorcheck unlock by a non-owner (EPERM), broadcast to 2 waiters, pthread_once
  with 3 threads, a timedjoin_np loop, cond_wait with a recursive mutex, a recursive read lock while a
  writer waits, recursive and errorcheck static initializers with trylock and timedlock, and an adaptive
  static initializer (a self-relock is found): all correct in both modes.

## Triage (coordinator, 2026-12-10)
Rerun by me: all three majors confirmed.
- 1 shared_ptr: already fixed (next b30d94b); sp2.cc clean on the fixed runtime.
- 2 call_once throw: fixed by coordinator (pthread_once resets on throw), test call-once-throw.cc.
- 3 seqlock -g unbounded (fence in the reader loop keeps it unmarked): dispatched to the pass.
- 4 minor, set_value_at_thread_exit via uninstrumented xchg in libstdc++.so: TI-7 family, recorded.
