# Gate 42: robust-tis (TI-32, TI-8 partial, TI-11, TI-16)

Diff: `git diff 0006ced..robust-tis` in `wt-robust` (b3b256e, d8e005a, 71ff2d6, 11b7f73).
The built `libmodel.so` matches HEAD (clean tree, built after the last source change).
Plugin: `lib-next/libCDSPass.so`. Base runs use `lib-next/libmodel.so` (= 0006ced).
Reproducers are in `logs/gate42/repro/` (`build.sh SRC OUT [cflags]`, `run1.sh EXE "OPTS" [tmo]`; `C11=` picks the libmodel directory).

## Verdict

**Not ready to merge as is: four majors.**

- TI-32 is sound for every case in the brief:
  - A == B;
  - a moved waiter woken on B, or timing out there;
  - bitsets;
  - wake/move completeness;
  - windows, finish=run, randomized execution replay.

  It has one -g defect: two requeues that run in opposite directions at the same time.
- TI-16 now misclassifies program code as allocator code in two realistic shapes, which is a regression from base. It also leaves jemalloc + C++ hanging under -g.
- TI-11 is clean.
- TI-8 is fine as a partial fix.

## Suites (all pass)

| suite | result | log |
|---|---|---|
| test/regress/run.sh (4 chunks, CDSPASS=lib-next) | 377+352+351+382 = **1462 passed, 0 failed** | logs/gate42/regress.[0-3].log |
| test/hybrid/fork-replay.sh | **46 passed, 0 failed** | logs/gate42/fork-replay.log |
| test/trust/window-scripts.sh | **9 passed, 0 failed** | logs/gate42/window-scripts.log |

## Majors

### M1 (TI-16, regression): a shared library that defines malloc *and* holds program code loses all its mutexes. Randomized execution hangs; -g reports a false race.

`mutex_from_allocator` treats every call whose return address lies in the object that defines the process's malloc as allocator-internal. That object can also contain application code. Examples:
- Chromium-style component builds: `libbase.so` holds the allocator shim plus `base::Lock`.
- Any `.so` that links a static jemalloc/tcmalloc and exports `malloc`.

Its `pthread_mutex_lock` calls go to glibc, so the model sees no synchronization. Because all model threads share one kernel thread, a contended glibc lock blocks the whole process. No note is printed.

Repro: `repro/app/`. `libapp.so` is built with the pass, with `-DDEFINE_MALLOC` (malloc forwards to `__libc_malloc`) and `app_work()`: lock; plain read; atomic op; plain write; unlock. `main` runs it in 2 threads (`-lapp` before `-lmodel`).

| libmodel | -x50 | -g |
|---|---|---|
| new | **hang** (killed at 60 s, even `-x1`) | **`[BUG] Data race`** in `app_work` (false) |
| base | 50 complete, 0 buggy | 2 complete, 0 buggy |

The same library without `DEFINE_MALLOC` runs clean on new.

Fix direction: decide by "allocator *entry* on the stack" rather than by the code region. For example, wrap the allocator's exported malloc/free/calloc/realloc/memalign/posix_memalign/aligned_alloc/malloc_usable_size: resolve the next definition, set a per-thread `in_alloc` depth around it, and test that depth instead of the RA. Cheaper option: apply the RA rule only when the allocator object is a known allocator (soname `libjemalloc`/`libtcmalloc`/`libmimalloc`, or `LD_PRELOAD`ed). Either way, print a one-line note naming the object whose locks skip the model.

### M2 (TI-16, regression): a program callback that the allocator invokes, and that tail-calls `pthread_mutex_unlock`, is classified as the allocator's. The program mutex is then remembered, giving a false deadlock in randomized execution and a hang under -g.

Allocators call program hooks: jemalloc extent hooks (ClickHouse uses custom arenas), tcmalloc MallocHook, mimalloc callbacks. A hook that ends with `pthread_mutex_unlock(&m)` compiles to `jmp pthread_mutex_unlock@plt` at -O2. Its return address is then inside the allocator, so:
1. The unlock goes to glibc while the model still holds `m`.
2. `m` is entered into `alloc_objs`, so every later operation on it, from any caller, is glibc's.

This is the "tail calls carry the caller's return address" reasoning applied in reverse. The remembered-object set is what turns a single misclassified call into permanent misclassification.

Repro: `repro/hook/`. `liballoc.so` (the "allocator") defines malloc and calls `alloc_hook()`. `main.c`'s hook is `lock(m); bump(); unlock(m)`, and objdump confirms `jmp pthread_mutex_unlock@plt`.

| libmodel | -x30 | -g |
|---|---|---|
| new | **30/30 `[BUG] Deadlock detected`** | **hang** (60 s) |
| base | 30 complete | 6 complete |

Fix directions:
- The entry-depth test from M1 must be cleared while a program callback runs. It cannot tell a hook from the allocator by itself.
- Independently, do not route an object to glibc, and do not remember it, if the model already knows it. The execution's mutex map has every mutex whose init or lock was a model event, and an unlock of such a mutex must stay modelled.
- Note objects only on init or lock, never on unlock or trylock alone.

### M3 (TI-16, incomplete; also on base): with jemalloc `LD_PRELOAD`ed, -g still hangs on a 12-line C++ program.

`repro/cxxmutex.cc`: 2 `std::thread`s, each does `new`/`delete` and `std::mutex` + `std::condition_variable` `notify_all`; main waits.
- Without preload: `-g -G` gives 10 complete.
- With `LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libjemalloc.so.2`: `-x100` is fine, but `-g` **hangs** on new (and on base). The process sleeps; 0% CPU.

gdb (`follow-fork-mode child`) shows the chain:
1. Thread start: glibc `allocate_dtv` calls `calloc`, which is jemalloc's.
2. jemalloc calls **`memmove` → libmodel's `memmove` (mymemory.cc:183) → `raceCheckReadMemop`** on jemalloc metadata.
3. That is a race, because jemalloc's lock is now glibc's and creates no hb: `memopReportRace`.
4. `model_backtrace` → glibc `backtrace` → `dlopen("libgcc_s.so.1")` → `malloc` → jemalloc → `pthread_mutex_lock` on the arena lock this thread already holds.
5. Self-deadlock in the kernel.

So TI-16 makes the allocator's locks invisible but not its `memcpy`/`memmove`/`memset`. The author's "jemalloc runs match" holds for the C programs (`c2.c`, `app` plain, and the `preload-allocator.c` toy), not for this one.

Fix:
- Route the allocator's mem* calls to the raw versions, with the same test as the locks.
- Independently, make race reporting from inside the allocator impossible, or pre-load libgcc_s at init so that `backtrace` never allocates during a report.

### M4 (TI-32, -g only): two concurrent requeues in opposite directions (A→B and B→A) give a false `Deadlock detected` and duplicate graphs.

Each requeuer's tentative join on its source queue stays until its leave. Each one's `Q_ADD` on its target is a probe while the target has another thread's tentative entry (`e[i].tent && e[i].ctid != c`). So R1 (on A, adding to B) waits for R2's entry on B, and R2 (on B, adding to A) waits for R1's: a cycle. The kernel takes both bucket locks in a fixed order (`double_lock_hb`), so this never deadlocks.

Repro: `repro/rq-cross.c`. Waiters on a and on b; `r1: REQ(a,0,1,b)`; `r2: REQ(b,0,1,a)`; then main sets the words and wakes both.

| libmodel | -x500 | -g -G -v1 |
|---|---|---|
| new | 500 complete | **buggy 1 (Deadlock), DUPLICATE executions: 14**, complete 51 |
| base | 500 complete | complete 25, buggy 0, no duplicates |

The -v1 log is `repro/rq-cross.v1.out`. The same-direction and mixed cases have no duplicates and no false bugs:
- `rq-v1`: two concurrent A→B requeues;
- `rq-v2`: A→B with a concurrent B waiter;
- `rq-v3`: A→B racing a B wake;
- `rq-combo`, `rq-same`, `rq-timeout2`, `rq-bitset`, `rq-condvar1`: all 0 duplicates under -G.

Prevalence is low: crossed requeues are rare in real code. It is still a false report and an optimality bug.

Fix: a `Q_ADD` should not wait for another requeuer's tentative entry, only for a waiter's (the waiter's word check is what must be atomic). Alternatively, join the target queue too, in address order, as the kernel locks.

## TI-32 checks that passed (no finding)

- **A == B** (`rq-same`): -x200 clean; -g -G gives 39 complete, 0 buggy, 0 duplicates. The kernel allows A == B for non-PI requeue and leaves the waiter in place. The model's move-then-append order does not matter, because -g explores every pick.
- **Moved timed waiter**:
  - `rq-timeout`: the waiter times out on B; a later `WAKE(b,1)` returns 0.
  - `rq-timeout2`: with a real waiter on B, `WAKE(b,1)` wakes that waiter, so there is no stale entry.

  Both are clean in -x300 and -g -G. The deadline is carried over (`np->set_time`). A timeout cannot fire between `Q_MOVE` and `Q_ADD`: the requeuer is glued in randomized execution and finish=run, and in -g timeouts fire only when nothing else runs.
- **Bitsets** (`rq-bitset`): the moved waiter keeps bitset 1, so a `WAKE_BITSET(b, 2)` returns 0 and `WAKE_BITSET(b, 1)` finds it. The requeue's own wake and move ignore the bitset, as the kernel does.
- **-g completeness** (`rq-combo`, 3 waiters, `REQ(a,1,1,b)`): each of the 6 (woken, moved) combinations is reachable, each as an assertion in its own build. Every run gave 1336 complete and 0 duplicates.
- **PI**: `FUTEX_WAIT_REQUEUE_PI` and `FUTEX_CMP_REQUEUE_PI` print "unsupported futex operation 11/12" and return `ENOSYS`.
- **Old-glibc-style condvar** (broadcast = `CMP_REQUEUE` onto the mutex word; `repro/rq-condvar*.c`):
  - 3 waiters: -x3000 clean.
  - 1 waiter: -g -G gives 432 complete, the same as the wake-all version and as base.
  - 2 waiters: -g -b 60 clean, but neither the requeue version nor the wake-all version finishes in 400–500 s. That is state space, not a defect.
- **Windows** (`--window=3..15`, and `--window-finish --window-threads=…`) over all the requeue programs: no internal errors, refusals, false deadlocks or divergences. The rq-combo assertion is found by a window.
- **Randomized execution record/replay**: 40/40 rq-combo scripts replay with a matching hash, including glued steps with `notify=4 notify=2`.
- **scale-prefix**: `git merge-tree robust-tis scale-prefix` has no textual conflict. The lazy prefix routes every action with a `qop` through `adoptCv`, so `Q_MOVE`/`Q_ADD` follow. Re-run the requeue tests after that merge.

## Minors (one line each)

- m1 TI-32: `willWrite` takes a `Q_ADD` (NOTIFY_ONE) on an empty target to be "no write", though it always writes. This affects the replay ordering heuristic and the `-b` RMW cut (`trust.cc:457`). It predates the branch for an empty `Q_WAKE`.
- m2 TI-32: `q_move_thread` leaves `qmove_idx`/`qmove_join` stale after the add (only `qmove_by` is cleared). This is harmless today but fragile.
- m3 TI-16: no note when an allocator object is detected. A user cannot tell that locks skip the model (cf. M1).
- m4 TI-16: `pthread_mutex_destroy` (and the aliased `__pthread_mutex_destroy`), `timedlock`/`clocklock` and rwlocks have no allocator check. An allocator's destroy reaches the model on an object it never saw.
- m5 TI-16 + TI-11: with a program wrapper (ClickHouse ClickHouse's thread-wrapper component) and a preloaded allocator, the allocator's lock calls reach the exe's wrapper first, so the RA is the program's and they are modelled again (checked: `mutex_interpose` + jemalloc runs fine, but the TI-16 benefit is lost).
- m6 TI-8: any fault inside `print_trace` is reported as "a fault while unwinding the stack", including one in libmodel's own symbolization code. A libmodel bug there is masked, though the original fault is still reported.
- m7 TI-8: a `siglongjmp` out of libgcc's FDE search can leave its `object_mutex` (glibc's, via `model_unwinder_own`) held. Under -G, where the other threads go on, a later trace from another model thread would block on it. This is rare: only frames registered with `__register_frame`.
- m8 (pre-existing): randomized execution-recorded futex scripts never replay under `-g --replay`. 20/20 diverge for a plain wait/wake program, and 40/40 for requeue.
- m9 (pre-existing): a futex `syscall` made before the model exists (no model call yet in main) goes to the kernel. A `REQUEUE_PI` there returned the kernel's answer, not `ENOSYS`.

## Constraints

- TI-11: no system library imports `__pthread_mutex_*` (all `.so` in /usr/lib/x86_64-linux-gnu were scanned). libc calls its own copies through hidden aliases and has no relocations for them. libstdc++ goes through `pthread_mutex_lock`. libmodel's real-lock path is `dlsym(RTLD_NEXT, "pthread_mutex_lock")` and makes no PLT calls to `pthread_mutex_*` (objdump: 0), so it cannot recurse. A wrapper in a constructor creates the model early, exactly as a direct `pthread_mutex_lock` already did. The ClickHouse `mutex_interpose` repro: 5×`-x5` and `-g` are clean.
- TI-16 applies only when the defining object is a shared library ahead of libmodel: `LD_PRELOAD`, or `DT_NEEDED` before `-lmodel`. An allocator linked into the executable (ClickHouse and ArangoDB static jemalloc), or after libmodel, is still modelled, with TI-16's original costs.
- The ClickHouse, ArangoDB and RocksDB benchmark builds use system malloc (ClickHouse `ENABLE_JEMALLOC=OFF`; the others have no allocator in their scripts), so TI-16 does not change them.
- mimalloc and tcmalloc are not installed and were not tested. tcmalloc's SpinLock calls `syscall(SYS_futex)`, which libmodel models whatever the caller.
- TI-8 remainder (V8's handler entering the model) is open, as the issue says.
- `ulimit -v 8000000` and `timeout -s KILL` were used everywhere. No processes remain, and scratch was removed.
