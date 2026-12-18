# M6 shadPS4: status

**Result: the instrumented build succeeds. No protocol-conformant workload exists
without a PS4 executable, and none may be downloaded.** Under C11Tester the
emulator crashes on its first log line (a libmodel `pthread_self()` problem, below).

* Repo: shadps4-emu/shadPS4 @ `6e1902d9fd6176739b22c131e49d5584014f6fac`, in
  `src/shadps4`. Shallow fetch, then `git submodule update --init --recursive --depth 1`
  (all dependencies are vendored submodules, about 50).
* Top atomic files (CSV): `src/core/libraries/kernel/threads/pthread.cpp`,
  `threads/mutex.cpp` (HLE of the guest's libkernel pthreads and mutexes),
  `libraries/audio/audioout.cpp`, `libraries/font/font.cpp`.

## Build
```
bin/dk scripts/shadps4/build.sh c11      # -> src/shadps4/build-c11/shadps4 (2550 steps, -j8, ~35 min)
```
The script uses `-DENABLE_DISCORD_RPC=OFF -DENABLE_UPDATER=OFF -DENABLE_TESTS=OFF`,
Release, and `--gcc-install-dir=.../15`. The vendored externals (protobuf, abseil,
libressl, SDL3, ...) are instrumented too. The build passes with no CDSPass errors;
the log is `scripts/shadps4/build-c11.log`.
Instrumentation exceptions: none. I made no native build: with no workload there is
nothing to time. `scripts/shadps4/build.sh native` would make one.

## Workload search (protocol §2.6)
* (a) Tests (`tests/`, `ENABLE_TESTS`): settings, ngs2, gcn (shader recompiler), http,
  and net/net_lib/net_kernel. None compiles `kernel/threads/pthread.cpp`,
  `threads/mutex.cpp`, `font.cpp` or `audioout.cpp`. The net_lib tests replace guest
  pthreads with `tests/stubs/net_lib_kernel_stub.cpp`. So no test reaches the target
  components. (The tests also download googletest through FetchContent.)
* (c) Whole program: `shadps4 <game>` needs a PS4 executable (eboot.bin), and the
  HLE pthread and mutex code runs only when guest code calls libkernel. No game or
  firmware is available. Homebrew would need the OpenOrbis toolchain, which is not
  available and would amount to new workload authoring.
* Even with an executable, whole-program runs look infeasible under the model.
  Guest code runs natively, so it is uninstrumented. Guest threads switch to guest
  stacks (`core/thread.cpp`, `StartOnGuestStack`) and set GS/FS through
  `arch_prctl`/sigaltstack (`core/tls.cpp`, `core/thread.cpp`). Guest spinning on HLE
  atomics would also be invisible to the model.
* What a (b) harness would need: 2 or 3 host threads calling
  `posix_pthread_mutex_lock/unlock/trylock`, `posix_pthread_once`,
  `posix_pthread_cond_*` and `posix_pthread_create/join` directly. These are C++
  functions with SysV ABI, so they are callable from host code. A minimal
  libkernel/Core stub, as in `tests/stubs`, would also be needed. A separate session
  must write it.

## Runs
| command | result |
|---|---|
| `C11TESTER="-v1 -x2" HOME=<scratch> shadps4` (no args) | prints usage. 2 executions, 0.07 s. The program has no threads. |
| `... shadps4 /nonexistent/eboot.bin` | **segfault before any thread exists** (below), then hangs in libmodel's SEGV handler |

The no-args run needs a writable HOME. Otherwise it throws
`filesystem_error ... ~/.local/share/shadPS4`; the run scripts use
`scripts/shadps4/run/home`.

## Findings
None about shadPS4 itself.

## Tool problems
1. **`pthread_getname_np(pthread_self(), ...)` segfaults.** The first `LOG_*` call goes
   `main` -> `Common::Log::VLog` -> `Common::GetCurrentThreadName()` ->
   glibc `pthread_getname_np` with libmodel's integer `pthread_self()` (1). glibc
   faults at `0x2D1`. This is the same class as the libgomp/`pthread_getaffinity_np`
   crash in `status/qgc.md` (T1).
   Repro: `scripts/shadps4/gnrepro/getname.c`. Build it with `bin/cc getname.c -o getname`
   and run it with `C11TESTER="-v1 -x1"`. It prints "Segmentation fault at 00000000000002D1"
   and then spins.
   Suggested fix: intercept `pthread_getname_np` (libmodel already intercepts
   `pthread_setname_np` and `pthread_getattr_np`), or have `pthread_self()` return
   real handles.
2. **Runs that segfault cannot be killed with `timeout`.** `mprot_handle_pf`
   (`model.cc:44`) spins in `while(1)` in the forked execution process.
   `timeout -s KILL N prog` kills only the C11Tester parent. The spinning child is
   reparented and keeps running at 100% CPU, holding stdout open, so the pipe and
   the `bin/dk` container never finish. Observed with `ps`: the parent was in
   `do_wait`, and the child was in state R at 100% CPU. A `docker kill` was needed.
   A suggested fix is to exit, or `abort()`, unless a debugger is attached or an
   env flag is set, or to put the children in the parent's process group and kill
   them on exit.

## What remains
A (b) harness for the HLE pthread/mutex layer, written by a separate session. Fix 1
is needed before any shadPS4 code path that logs can run under the model.

## Harness runs 2026-12-09 (arm D: C11Tester on the frozen harnesses)

Harnesses: `harness/shadps4/{pthread,audioout,font}`, frozen 06:15Z. `sha256sum -c` on
`FROZEN.sha256` (comment line dropped): all 15 files OK, before and after the runs.
`build.sh` writes `obj/` and `harness` next to its sources, so the hashed files were copied
to `scripts/shadps4/hsrc/` (same layout, `common/` included). The copy's hashes match too
(`hsrc/hashcheck.txt`). I did not modify, rebuild or delete anything in `harness/shadps4`.
(The `harness` binaries and `obj/` already there are native builds by the author. They are
not in FROZEN.sha256.)

Build: `bin/dk env CXX=$B/bin/c++ scripts/shadps4/hsrc/<c>/build.sh`, binaries copied to
`scripts/shadps4/hbuild/<c>/`. Script: `scripts/shadps4/run-harnesses.sh`, logs in
`scripts/shadps4/logs/`. All three build with no CDSPass errors or warnings, and they link
libmodel. Uninstrumented: FreeType and zlib (font, from `build-native`, the build.sh default),
libstdc++/libc. fmt is header-only and instrumented.

Harness review: I found no evidence that a harness is wrong. The pthread harness sends no
host signals: shadPS4 emulates guest signals in user space (atomic pending counts plus a
`std::counting_semaphore`). `WakeForSignal` returns at `pthread.cpp:1029` because the harness
threads have no `native_thr` (documented in the harness README). So sigwait, pthread_kill
and the masks need no signal modelling in C11Tester. The model sees only atomics and futexes.

### Results
| harness | randomized execution `-x1000` | time/exec (native) | `-g` (30 min limit) |
|---|---|---|---|
| pthread | 1000 run, **165 and 147 deadlocks** (2 runs) | 2.7 ms (0.74 ms per process) | crashes in execution 1 (T3) |
| audioout | 1000 bug-free in 7 of 9 runs; 2 runs aborted by T2 | 7 ms | crashes in execution 1 (T3) |
| font | aborted in execution 1 in 5 of 5 runs (T1), after 3 race reports | — | `-g` and `-G`: 1 execution (data race), then "Model-checking complete" |

No exhaustive run got anywhere near the 30-minute limit.

### Findings
* **F1 pthread: lost wakeup in `posix_sigwait`. Real shadPS4 bug (store-buffering).**
  W: `in_sigwait.store(true, release)` (`exception.cpp:514`), then the pending counts are
  loaded with acquire (`FindPendingSignal`, `pthread.cpp:961`), then `SignalSema().acquire()`
  (`exception.cpp:528`). P: `pending_signal_counts[sig].fetch_add(release)`, then
  `in_sigwait.load(acquire)`, and it posts the semaphore only if that load is true
  (`pthread.cpp:938-941`). Both loads may read the old value, so W sleeps forever.
  Trace (gdb on a deadlocked first execution, `logs/pthread-deadlock-trace.log`): P1 and P2
  have finished (#44, #47). Their 4 `in_sigwait` loads read 0 (#29, #31, #39, #42). W stores
  `in_sigwait`=1 (#440), reads the SIGUSR1 count 0 from the *initial* value (#441, even though
  #30/#35/#36 made it 3), and blocks in `exception.cpp:529` on the semaphore futex (count 0).
  Reproduced in the 30-line `scripts/shadps4/repro/sigwait_sb.cpp`: release/acquire gives
  383/1000 deadlocks. The `-DORD=std::memory_order_seq_cst` control gives 0/1000, and under
  `-g` 21 executions with 0 bugs. The outcome is allowed by C++. On x86 it needs W's store to
  be still buffered while P's locked `fetch_add` and its load run: a narrow window, but
  possible. In the model, the stale read comes long after the producers have finished. That
  is legal (no happens-before), but real hardware cannot show it at that point.
* **F2 font: data races on the library and context spin-lock words. Real C++ data races
  (mixed plain/atomic).** `AcquireLibraryLock` reads `lib->lock_word` plainly
  (`font_internal.cpp:802`) and then CASes it through `std::atomic_ref`. `ReleaseLibraryLock`
  releases with a plain store (`:826`). The same pattern appears on the context lock word in
  `sceFontOpenFontMemory`: plain read at `font.cpp:3760`, `atomic_ref` CAS at `:3762`, plain
  `*ctx_lock_word = 0` at `:3815`. These races are reported in every run, between threads 2–4
  (T1–T3 of the harness). The plain release store means that, in the C++ model, nothing
  orders the critical section before the unlock. On x86 with this compiler it is probably
  benign. This is UB in C++.
* audioout: no program finding (about 7000 bug-free executions).

### Tool problems (repros in `scripts/shadps4/repro/`; tool not modified)
* **T1 SIGFPE in `RandomScheduler::selectWrite` (`random() % 0`) on a mixed plain/atomic spin lock.**
  `spinlock_mixed2.cpp` (2 threads; `spinlock_mixed.cpp` has 3) crashes on every run in
  execution 1. In the gdb trace (`dbg/g3.gdb`), the plain release store is converted by
  `convertNonAtomicStore` with seq_number 6, *the same seq as the thread's CAS (RMW) before
  it*. T3 first reads the RMW (CAS fails). On retry the converted store is its only
  candidate, `r_modification_order` rejects it, `rf_set` becomes empty, and the code divides
  by zero (`execution.cc:480`). Likely cause: the converted store is ordered before its
  thread's RMW in mo (same clock). Also, `convertNonAtomicStore` reads 8 bytes for a 4-byte
  location (value 0x100000000 picks up the neighbouring variable). Blocks all randomized execution of
  the font harness.
* **T2 `pthread_mutex_trylock` on a mutex that is not yet in the mutex map**
  (`std::mutex` has a constexpr constructor, so `pthread_mutex_init` is never called) passes a
  NULL `snapmutex` to `try_lock`, and `process_mutex` segfaults at `execution.cc:531`.
  `pthread_mutex_lock` has the lazy-init check (`pthread.cc:98`), trylock does not
  (`:116`). It happens when `AdjustVol` (`audioout.cpp:208`, `try_to_lock`) is the first to
  touch a freshly opened port's mutex. Repro: `trylock_first.cpp` (deterministic).
* **T3 `-g`/`-G`: SIGSEGV in `should_wake_up(NULL)` from `wake_up_sleeping_actions`.**
  A thread in the sleep set has no pending action. Any condvar or futex wait triggers it
  (`cv_wait.cpp` crashes after 3 executions; pthread and audioout crash in execution 1). This
  is the same crash as `scripts/pcsx2/grepro/cv.cc`.
* T4 (minor): with `-G` (font), TruSt stops after the first execution, which has a data race
  ("Model-checking complete", 1 execution). It does not explore further.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* Tool problem 1 (`pthread_getname_np` segfault, `gnrepro/getname.c`): **FIXED (6919b54)**, 3/3 complete.
* Tool problem 2 (segfaulting run cannot be killed): **FIXED (6919b54)**: a segfault is reported per execution (`[BUG] Segmentation fault`), the run continues and ends normally.
* T1 SIGFPE empty rf_set: **FIXED (6919b54)**. `spinlock_mixed2.cpp` and `spinlock_mixed.cpp` (`-std=c++20`) 20/20 complete; only the real plain/atomic race reports remain.
* T2 trylock on an unmapped mutex: **FIXED (6919b54)**, `trylock_first.cpp` 10/10.
* T3 `-g` crash in `should_wake_up`: **FIXED (6919b54)**, `cv_wait.cpp` `-g` 5/5 complete.
* T4 `-G` stops after the first execution: **FIXED (6919b54)**: `hbuild/font/harness` `-G` keeps exploring (killed at 120 s); `-g` stops at the first race by design.
