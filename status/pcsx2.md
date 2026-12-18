# M4 PCSX2: status

**Result: it builds (instrumented and native). It cannot run a protocol-conformant
workload on the target components.** No test or headless mode reaches
MTGS/MTVU/GSCapture/VMManager without a PS2 BIOS or a GS dump, and neither is
available. Two C11Tester gaps would also block MTGS/MTVU if a workload existed
(see "Tool problems").

* Repo: PCSX2/pcsx2 @ `90d95dd5a695e716177ea94d38af577c6f676f75` (shallow fetch), in `src/pcsx2`.
* Top atomic files (CSV): `pcsx2/MTGS.cpp` (SPSC ring, CPU thread to GS thread),
  `pcsx2/GS/GSCapture.cpp` (encoder thread), `pcsx2/MTVU.cpp` (VU1 ring),
  `pcsx2/VMManager.cpp`.

## Build

Dependencies missing from the c11bench image were built natively (clang-21, not
instrumented) into `deps/pcsx2/prefix` by `scripts/pcsx2/deps.sh`:
plutovg 1.3.2, plutosvg 0.0.7, rapidyaml 0.12.1, libpcap 1.10.5, and FFmpeg 7.1.1
(headers plus shared libraries, `--disable-everything`; PCSX2 needs only the headers
and dlopens the libraries). The apt equivalents would be: libavcodec-dev,
libavformat-dev, libavutil-dev, libswresample-dev, libswscale-dev, libpcap-dev,
plus plutovg/plutosvg/rapidyaml dev packages.

Features turned off to avoid more missing dependencies: `ENABLE_QT_UI=OFF` (would
need KDDockWidgets; the Qt UI would also hit the Qt problems in `status/qgc.md`),
`USE_VULKAN=OFF` (shaderc), `WAYLAND_API=OFF` (ECM), `USE_BACKTRACE=OFF` (libbacktrace).

```
bin/dk scripts/pcsx2/deps.sh
bin/dk scripts/pcsx2/build.sh native   # -> src/pcsx2/build-native/bin/{pcsx2-gsrunner,common_test,core_test}
bin/dk scripts/pcsx2/build.sh c11      # -> src/pcsx2/build-c11/bin/...
```
Both builds pass (703 steps, `-j8`). The instrumented build reports no CDSPass
crash or error; logs are in `scripts/pcsx2/build-{native,c11}.log`.
The script passes `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15`, because clang
picks gcc 16, which has no libstdc++ headers in the image.
Instrumentation exceptions: none (no PLAIN_SKIP or NATIVE).

## Workload search (protocol §2.6)

* (a) Existing tests: `tests/ctest` contains only `common_test` (string, path,
  filesystem, byteswap, x86emitter codegen) and `core_test` (patch parser, GS
  swizzle). Both are single-threaded, and neither touches MTGS, MTVU, GSCapture or
  VMManager. No other test exists in the tree.
* (c) Whole program: there are two entry points.
  * `pcsx2-qt`: VMManager refuses to boot anything except a GS dump without a PS2
    BIOS (`VMManager.cpp:1457`: "Playing GS dumps don't need a BIOS"). We have no BIOS.
  * `pcsx2-gsrunner` (headless, `-surfaceless`) replays a GS dump through VMManager
    and MTGS. It needs no BIOS, but it does need a `.gs` dump, which is captured
    from a game. The tree contains none, and the regression dumps are game-derived,
    so they were not downloaded. Without a dump, gsrunner exits before it creates
    its CPU thread.
* What would be needed: either (b) a new harness for the MTGS ring and MTVU ring,
  written by a separate session, or a synthetic GS dump (header, register state, a
  few GIF/vsync packets per `pcsx2/GS/GSDump.h`) fed to gsrunner. A synthetic dump
  is new workload authoring, so I did not write one. Even with a workload, the
  semaphore gap below would block MTGS/MTVU.

## Smoke runs (not target workloads)

| binary | native | C11Tester `-x2` | result |
|---|---|---|---|
| common_test | <0.01 s | 0.05 s | 37/37 PASSED under the model (no threads, so nothing to explore) |
| core_test | 0.01 s | 0.11 s | 82/82 PASSED |

## Findings
None. No target workload ran.

## Tool problems (relevant to running PCSX2)
1. **POSIX semaphores are not modelled.** PCSX2's `Threading::KernelSemaphore` /
   `WorkSema` (`common/Semaphore.cpp`), which the MTGS and MTVU wakeups use, is a
   `sem_t`, and libmodel does not intercept `sem_wait`/`sem_post`/`sem_timedwait`. When the
   waiter blocks in the kernel futex, the whole model stops.
   Repro: `scripts/pcsx2/semrepro/sem.c`. The waiter sets an atomic flag and calls
   `sem_wait`; main spins on the flag and then calls `sem_post`. Natively it prints "ok".
   Under the model, `C11TESTER=-x20 bin/dk timeout -s KILL 20 ./sem` hangs on every run
   (rc 124).
2. `common/Linux/LnxThreads.cpp` passes `pthread_self()` to
   `pthread_getcpuclockid` and stores it as a native handle. libmodel's
   `pthread_self()` returns a small integer, so glibc would dereference it. This is
   the same class of bug as the libgomp/`pthread_getaffinity_np` crash in
   `status/qgc.md`. Not exercised here.

## What remains
A workload for MTGS/MTVU: a (b) harness, or a synthetic or permitted GS dump.
After that, sem_t support in libmodel.

## Harness runs 2026-12-09 (protocol arm D: C11Tester, non-agentic, frozen harnesses)

Harnesses: `harness/pcsx2/{mtgs,threadedfilereader,mtvu}` (written by a separate
session, README there). `sha256sum -c` on the 16 files in `FROZEN.sha256`: all OK,
before and after the runs. No harness file was modified.
Script: `scripts/pcsx2/harness_runs.sh build|random|tfrloop|exhaustive`; outputs in
`scripts/pcsx2/hbuild/`.

### Build
`bin/dk env OUT=scripts/pcsx2/hbuild/<c> CXX=bin/c++ harness/pcsx2/<c>/build.sh`
(absolute paths in the script). All three build; CDSPass reports nothing; no
PLAIN_SKIP/NATIVE. Note: `bin/dk` does not forward `OUT`/`CXX`, so my first attempt
(`OUT=... CXX=... bin/dk build.sh`) silently rebuilt the *native* binaries into
`harness/pcsx2/<c>/build/` (untracked build output, not in FROZEN.sha256, same
default compiler as the author's build). Native timing below uses those binaries.

| harness | native | C11Tester per execution | `-x1000` result |
|---|---|---|---|
| mtgs | 0.83 ms | 34 ms (34.2 s / 1000) | 578 bug-free, **422 "Deadlock detected"** (F1) |
| threadedfilereader | 1.39 ms | 3.2 ms (invalid, see H1); 17.6 ms per fresh `-x1` process | in one process: exec 1 race F2, execs 2–1000 abort (H1). 1000 fresh `-x1` processes: 706 clean, **294 report F2**, 0 assertion failures |
| mtvu | 0.91 ms | 56 ms (55.9 s / 1000) | 1000 bug-free, no race |

Exhaustive (`-g`, 30 min cap): no harness gets past the first execution.
mtgs 6 runs: 3 SIGSEGV, 3 stop after 1 execution; mtvu 6+6 runs (`-b 5000000` for the
second six): 7 SIGSEGV, 5 stop after 1 execution; threadedfilereader 7/7 SIGSEGV.
The non-crashing runs print "Model-checking complete … Total executions: 1" with
"TruSt: complete 0, blocked 1, pruned 1", i.e. nothing was explored (and the
randomized mode deadlock F1 is not found). Each run took < 1 s. See T1.

### Findings
**F1 – MTGS shutdown deadlock (mtgs, 422/1000). Classification: C11-only
behaviour in PCSX2 (allowed by the C++ memory model for the orders used; not
observable on x86-TSO, and I believe not on ARMv8 either).**
gdb at `ModelChecker::assert_bug` (`hbuild/gdb/loop.sh`, `deadlock.gdb`; three
captures, outputs `hbuild/gdb/mtgs.deadlock*.out`): CPU thread completed (all
CHECKs passed), main blocked in `pthread_join` (in `MTGS::ShutdownThread`), GS
thread blocked in `sem_wait` from `WorkSema::WaitForWork` at MTGS.cpp:168. Memory at
that point: `s_shutdown_flag == true`, `s_open_flag == false`,
`s_sem_event.m_state == INT_MIN+2` (Kill's INT_MIN plus main's `fetch_add(2)`).
Sequence: after `WaitForClose` the GS thread posts `s_open_or_close_done`, then runs
`s_sem_event.Reset()` (`m_state = RUNNING_0`, plain seq_cst store, MTGS.cpp:197).
Main's `ShutdownThread` stores `s_shutdown_flag=true` (release) and
`NotifyOfWork()` (`fetch_add(2, release)`, reads the DEAD value, so no `sem_post`).
C11 lets the `fetch_add` sit before `Reset` in modification order; the GS thread
then reads its own `RUNNING_0`, has no happens-before edge to main's flag store,
reads `s_shutdown_flag == false` (MTGS.cpp:162), goes to SLEEPING and waits
forever. On hardware, the locked RMW and the seq_cst store are totally ordered, so
the flag would be visible. The harness call sequence (WaitForClose, then
ShutdownThread) mirrors VMManager.cpp:1768/456.

**F2 – data race on `ThreadedFileReader::m_quit` (threadedfilereader). Classification:
real data race in PCSX2 (UB by the standard, benign in practice).**
`~ThreadedFileReader` writes `m_quit = true` (plain `bool`) at
ThreadedFileReader.cpp:27 *before* taking `m_mtx`; the read thread reads it under
`m_mtx` at :64 (`while (!m_requestSize && !m_quit)`) and :67 (`if (m_quit)`).
Threads: main (C11Tester thread 1) writes, read thread (thread 2) reads.
Trace (from `hbuild/threadedfilereader.x1000.out`, symbolized with addr2line):
```
Race detected at location: raceCheckWrite8 <- ThreadedFileReader::~ThreadedFileReader()
  ThreadedFileReader.cpp:27 <- unique_ptr dtor <- main (harness.cpp:100)
Data race detected @ address ...108:  Access 1: read in thread 2   Access 2: write in thread 1
```
Read-side variant: `raceCheckRead8` at ThreadedFileReader.cpp:64 and :67, thread 2,
against the write in thread 1. 166 of the 294 failing processes report the write side, 128
the read side. Benign because the writer then locks/unlocks `m_mtx` and notifies,
so the reader cannot miss the flag; fixing it needs `std::atomic<bool>` or a write
under the lock.

### Harness note (for the author; evidence only, not changed)
**H1 – threadedfilereader is valid for one execution per process only.**
`main` creates the image with `mkstemp` before the first `pthread_create` (the
snapshot point) and `unlink`s it after the threads finish (harness.cpp:95,101).
C11Tester restores memory but not the file system, so execution 2 onwards fails:
`hbuild/threadedfilereader.x1000.out`, 999 × `CHECK failed: reader->Open(s_path,
nullptr) (harness.cpp:55)` / `[BUG] Abort`, "bug-free 1, buggy 999". This is a
harness/tool interaction, not a PCSX2 bug. Workaround used without changing the
harness: 1000 fresh processes with `C11TESTER=-x1` (seed is the clock,
model.cc:611), `hbuild/tfr_loop.sh`. A fix would move `unlink` out of the explored
region or recreate the file per execution; needs the author's confirmation.

### Tool problems
**T1 – `-g` crash: SIGSEGV at 0x48 in `ModelExecution::should_wake_up`** called from
`wake_up_sleeping_actions` <- `check_current_action` <- `take_step`, during
`pthread_cond_wait`/`pthread_mutex_lock` (a sleep-set thread has a NULL pending
action). Minimal repro without PCSX2 code: `scripts/pcsx2/grepro/cv.cc` (one waiter on
a condition variable, one notifier), 24/40 `-g` runs crash; see `grepro/README` and
`grepro/cv.segv.out`. Not fixed. Second `-g` symptom (repro: the harnesses
themselves): runs that do not crash stop after one blocked + one pruned execution
and report completion.

### Not found / what remains
mtvu: no report in 1000 executions. Exhaustive results need T1 fixed (and the
early stop investigated); threadedfilereader exhaustive also needs H1 resolved.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T1 (`-g` SIGSEGV in `should_wake_up`): **FIXED (lib-next 6919b54)**. `grepro/cv.cc` `-g`: 5/5 runs complete (2 complete + 3 pruned), no crash.
* Second `-g` symptom (stop after 1 blocked + 1 pruned): gone. With `-g` the existing harnesses (`hbuild/*/harness`, LD_LIBRARY_PATH=lib-next) stop at the first bug, as designed: mtgs execution 2 and mtvu execution 4 report `Deadlock detected`. The mtvu `-g` deadlock (TI-49) is a **tool artifact, not a program deadlock**: triaged 2026-12-13 below.

### TI-49 triage (2026-12-13): mtvu `-g` "Deadlock detected" = tool artifact of the old CDSPass
`--record g%d.scr` on `hbuild/mtvu/harness` (lib-next): the buggy run is script 6 (reported as execution 4; two pruned ones are numbered too). Its end (`-g --replay g6.scr -v3`): T1 main in `pthread_join`, T2 MTVU in `sem_wait` (WaitForWork after CAS RUNNING_0 -> SLEEPING, 2.97), T4 MTGS finished, and T3 EE **spin-blocked at Semaphore.cpp:99**, the header of WorkSema::WaitForEmpty's loop. T3's load (3.46) read the stale RUNNING_0 (allowed), its CAS (3.47) then failed reading SLEEPING (-1), the latest value; the next iteration would see `value < 0` and return (WaitVU returns, IsDone holds, EE finishes, main's Close wakes MTVU). A randomized execution session replaying g6 shows T3 *ready* there and 3/3 randomized runs from that state complete. The harness binary was built 2026-12-09 with a CDSPass that emits `cds_spin_start`/`cds_spin_block`; that pass treats a failed-CAS iteration as a side-effect-free spin iteration and blocks the thread, although the loop's header exits on the CAS's old value, and the deadlock check then sees every read at the latest write. Minimal repro `scripts/pcsx2/repro/casexit.c`: with that pass (wt-halide-llvm/build) `-g` gives 1 buggy "Deadlock detected"; with lib-next's pass (`cds_spin_enter`/`cds_spin_exit`, which checks the old value before blocking) 0 buggy. The same harness sources rebuilt with lib-next's pass into scratch (frozen files unchanged): `-g` ran 4141 executions in 120 s with no bug report (not exhaustive). Verdict: no PCSX2 bug; the frozen binary's `-g` results need a rebuild with the current pass. Not a lib-next bug (already fixed in the pass).
* `pthread_getcpuclockid(pthread_self())` (item 2): **FIXED (6919b54)**, small check (both threads get a clock and read it, 3/3).

## Rerun on lib-next 32861de (2026-12-13): harnesses rebuilt with the current pass
Frozen sources unchanged (`sha256sum -c` FROZEN.sha256 all OK before the build). `harness_runs.sh` now takes `HB=<outdir>`,
`LIB=<lib dir>` (forwards `C11TESTER_DIR`/`CDSPASS_PLUGIN` into the container), `GTMO=<-g cap>` and runs under
`ulimit -v 8000000`. Build: `HB=$PWD/scripts/pcsx2/hbuild-next LIB=$PWD/lib-next scripts/pcsx2/harness_runs.sh build`
(all three build, RUNPATH lib-next, no pass warnings); outputs in `scripts/pcsx2/hbuild-next/` (the 12-09 binaries in
`hbuild/` are kept for comparison). Runs: `... random`, `... tfrloop`, `GTMO=600 ... exhaustive`.

| harness | `-x1000` | per exec (was) | `-g`, 600 s cap |
|---|---|---|---|
| mtgs | 594 bug-free, **406 `Deadlock detected`** (F1) | 3.4 ms (34 ms) | stops at execution 2: `Deadlock detected` = **F1** (0.7 s) |
| threadedfilereader | in one process: 1 + 999 H1 aborts. 1000 fresh `-x1` processes: 712 clean, **288 F2** (172 write side :27, 116 read side :64/:67; T1 vs T2), 0 other | 2.7 ms | exec 1 clean, exec 2 `[BUG] Abort` (H1, file already unlinked) |
| mtvu | 1000 bug-free, no race | 2.8 ms (56 ms) | **no bug report in 600 s** (~36 exec/s by `-v1`, so ~20k executions; not exhaustive). No summary printed: TI-50 |

Triage:
* **mtgs `-g` deadlock = F1 (already classified C11-only).** `--record` script of execution 2 (534 actions): GS thread
  (T2) runs `Kill` (CAS/fetch_or to DEAD 0x80000000, Semaphore.cpp:130), posts `s_open_or_close_done`, `Reset()` seq_cst
  store RUNNING_0 (Semaphore.cpp:137), reads `s_shutdown_flag`=0 (MTGS.cpp:162; main had not stored it yet), CASes to
  SLEEPING and blocks in the semaphore. Main joins EE, stores `s_shutdown_flag=true` and `NotifyOfWork` `fetch_add(2,
  release)` reads DEAD (0x80000000 -> 0x80000002): mo places it between Kill and Reset (no hb from Reset to main: main's
  only edge from T2 is via `s_open_or_close_done`, posted before Reset), so no `sem_post`; GS sleeps forever. Same
  sequence as F1. The `-g` report text "each blocked thread's reads already see the latest writes" is right: T2 is
  blocked on the semaphore, not spinning.
* threadedfilereader: F2 unchanged (288/1000 vs 294); `-g` cannot reach it past H1 (harness note, not changed).
* mtvu: the old TI-49 report is gone with the rebuilt binary, as predicted.
* Executions are 10-20x faster than with the 12-09 binaries (old pass + old library).
* New tool issue: **TI-50** (time-capped `-g`/random run killed by `timeout -s INT` prints no summary, exit 137; repro
  `scripts/pcsx2/repro/sigint_g.c`). Minor; does not affect bug detection.
