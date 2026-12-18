# M7 blink (jart/blink) — bring-up status

* Pinned SHA: `a19571e9226c895996c698dd6e242f352ad54bef` (shallow fetch).
* Checkouts: `src/blink` (C11Tester build), `src/blink-native` (clang-21 baseline + blink's
  musl cross toolchain for guest binaries).
* Scripts: `scripts/blink/` — `build.sh` (full reproducible build), `run.sh <N> <log>`,
  `classify.sh <bin> <log>` (groups race reports by top frame, tags `STATISTIC()` lines),
  `symbolize.sh`, gdb scripts, `repro/` (tool-bug reproductions), `out/` (logs).

## Build

Status: **OK** (default `MODE=`, i.e. `-O2 -g`, asserts on, JIT on, threads on).

```
cd src/blink
dk bash -c 'CC=/home/bdemsky/mc/benchmarks/bin/cc ./configure'
# config edits (see below): HAVE_SCHED_YIELD back on, HAVE_LIBUNWIND off, -lunwind dropped
dk bash -c 'make -j8 CONFIG_HOSTNAME=$(hostname) o//blink/blink'
```
Exact steps are in `scripts/blink/build.sh`. Gotcha: blink's Makefile re-runs `./configure`
(with the default `cc`!) whenever `$(hostname)` differs from `CONFIG_HOSTNAME` in config.mk;
every `dk` container has a fresh hostname, so pass `CONFIG_HOSTNAME=$(hostname)` to make.

Instrumentation exceptions: **none** (no PLAIN_SKIP / NATIVE). Build-config deviations:
1. `HAVE_SCHED_YIELD` re-enabled by hand in config.h: configure's probe program
   (`int main(){return sched_yield();}`) segfaults under libmodel (tool bug 1 below), so
   configure wrongly said "no". `HAVE_PTHREAD_PROCESS_SHARED` also flips to "no" (its probe
   uses fork + pshared mutexes); left off — it only matters for guest fork().
2. libunwind disabled in both builds (config.h `HAVE_LIBUNWIND`, `-lunwind` removed from
   config.mk LDLIBS). It is optional in blink (host backtraces on blink crashes only), but
   with it linked every C11Tester run died in execution 1 (tool bug 2 below).
3. `MODE=rel` (NDEBUG) cannot be used: under NDEBUG blink's JIT copies the machine code of
   the micro-op functions in `uop.c` byte-for-byte into generated code without checking
   for calls/RIP-relative operands (`GetInstructionLength`, uop.c:1585); the instrumented
   copies contain `call cds_*@plt` with now-wrong rel32 targets, so the guest jumps into
   the middle of random functions (observed: SIGSEGV in `SysPwritev2`). The default mode
   checks and falls back to calling the function. Not a C11Tester bug; inherent to
   "copy compiled code" JITs. (`uop.c` is a top atomic file, so it cannot be NATIVE'd.)

Native baseline: same tree configured with `CC=clang-21` (`src/blink-native`).

## Workload

Protocol option (c) (whole-program tier, project's own test binary), as suggested by the
selection doc: blink's own multithreaded guest test `test/func/lock_test.c` (spinlock via
`atomic_exchange` + `assert(b == a*2)`, joined via musl pthread_join/futex), reduced from
THREADS 4 → 2 and ITERATIONS 10000 → 5, built with blink's own musl cross gcc exactly as
`test/func/func.mk` does. Run: `blink lock_test_small.elf` (JIT on).

This exercises: guest clone → `SysSpawn` (host pthread_create per guest thread), the JIT
hook table and path construction in `jit.c` (top file 1), micro-op JIT `uop.c` (top file
2), guest `xchg`/`lock cmpxchg` emulation (`xchg.c`, `cmpxchg.c`), guest futexes (bus
mutex/condvars). `xadd.c` is probably not hit (musl's pthread code uses cmpxchg).

Ran `scripts/blink/run.sh 1000 out/x1000.log`:
* 1000 executions, 1000 complete / 0 buggy, **61.8 s total ≈ 62 ms/execution**
  (a single `-x1` run including startup: 0.09 s).
* Native: 1.1 ms per run of the reduced guest (process start dominated); the full
  4×10000 test takes 5 ms natively.

## Findings (as reported; 450 race reports in 1000 executions)

Most reports are on blink's `STATISTIC()` counters (`instructions_cached`, `path_count`,
`alu_ops`, `tlb_misses`, ...), documented best-effort and wrapped in
`IGNORE_RACES_START/END` (TSan annotations C11Tester does not honour). `classify.sh` tags
them `STAT`. Non-statistics race locations (second access shown; C11Tester prints only the
location of the reporting access):

1. `jit.c:751/757 LockJit/UnlockJit: if (jit->threaded)` vs `syscall.c:576 SysSpawn:
   m->system->jit.threaded = true;` — plain `bool` written by the spawning thread on every
   guest clone while already-running guest threads read it (first seen in execution 1).
2. `uop.c:1621-1622 GetMicroOpLength`: unsynchronized static hash cache `ops[]/len[]`
   (stack: CallMicroOp ← Jitter ← OpDecEvqp), read/written by several threads building JIT
   paths.
3. `jit.c:1640 RecordJitJump: jj->code = ...` (and adjacent fields) on a `JitJump` taken
   from a free list via `NewJitJump` (stack: Connect ← FuseBranchCmp/FuseBranchTest/OpJmp).
4. `dll.h:13-14 dll_init` (list node init) — 8 reports, not yet triaged.
5. `ResetTlb (reset.c:101)` / `FindPageTableEntry` entries in non-STAT stacks are again
   STATISTIC lines inlined into other frames.

No assertion failures, crashes or deadlocks in the guest or blink after the workarounds.
Reproduce: `scripts/blink/run.sh 1000 out/x1000.log; dk scripts/blink/classify.sh
src/blink/o//blink/blink scripts/blink/out/x1000.log | grep -v STAT`.
Not classified (benign vs. bug) — left for the experiment arms.

## C11Tester tool problems

1. **`sched_yield()` before the model exists segfaults.** `pthread.cc:52` does
   `model->switch_thread(new ModelAction(...))` without `createModelIfNotExist()`;
   `ModelAction::operator new` → `mspace_malloc(NULL)`.
   Repro: `scripts/blink/repro/sched_yield.c` (`int main(void){return sched_yield();}`),
   `dk cc sched_yield.c -o s && dk ./s` → SIGSEGV (rc 139). Effect: autoconf-style
   probes fail.
2. **pthread-key destructors that run after C11Tester's `tlsdestructor` re-enter the
   scheduler on a finished thread.** `tlsdestructor` defers itself to destructor round
   4 (PTHREAD_DESTRUCTOR_ITERATIONS) and then does THREAD_FINISH; a key created *after*
   C11Tester's key whose destructor also defers to the last round (libunwind's
   `trace_cache_free` does exactly this) runs afterwards on the same real thread and calls
   an intercepted function (`pthread_mutex_lock`). Meanwhile the joiner is in
   `Thread::freeResources` → `real_pthread_join`, so two real threads run
   `ModelChecker::getNextThread` concurrently: double `freeResources` → `mspace_free`
   abort, or SIGSEGV in `ModelExecution::get_parent_action` (garbage tid), followed by the
   SIGSEGV handler's `while(1)` spin. Also a spurious race report on the destructor's TLS
   write attributed to thread 1.
   Repro: `scripts/blink/repro/keydtor.c`:
   `dk cc -g keydtor.c -o keydtor && C11TESTER=-x10 dk timeout 30 ./keydtor` →
   "Segmentation fault ... get_parent_action" and a hang (rc 124). Natively prints `x=2`.
   In blink it showed as gdb traces in `scripts/blink/out/gdb-free.txt`.
3. (Minor, observability) When blink's process dies inside the model, no C11Tester
   summary is printed and the exit code is 0, and `C11RandomTmp*` files are left in the
   cwd.

## What remains

* Larger workloads (more threads/iterations, other guest tests such as
  `third_party/cosmo/2/clone_test.com`, which need cosmo binaries downloaded by make) not
  tried.
* Native timing of the full test vs. instrumented full test not compared (instrumented
  4×10000 would be far too slow).
* Triage of findings 1–4 is for the experiment arms, not done here.

## Rerun 2026-12-09 (tool e142e53)

Tool: c11tester e142e53 (includes 50d7da7 free/realloc forget model state, 4f58438/93bbe49
condvar waiter + libc getopt_long, e142e53 converted-store clock vectors) and the new CDSPass
(instruments stores to fields of escaping stack objects).

Rebuild (configure/config.h unchanged, all 151 objects recompiled with the new pass):
```
cd src/blink && rm -rf o/blink
dk bash -c 'make -j1 CONFIG_HOSTNAME=$(hostname) o//blink/blink'   # log: scripts/blink/out/rebuild-1209.log
```
Guest unchanged (`scripts/blink/lock_test_small.elf`, 2 threads × 5). Old binary and log kept as
`scripts/blink/out/old-pre1209/blink`, `out/x1000.pre1209.log`.

Run: `scripts/blink/run.sh 1000 out/x1000.log` → 1000 executions, 1000 complete / 0 buggy,
rc 0, **65.7 s ≈ 66 ms/execution** (before: 62 ms). No crash, hang or abort.

Races: **432 reports** (before 450). Classified with
`dk scripts/blink/classify.sh src/blink/o//blink/blink scripts/blink/out/x1000.log`
(`out/x1000.log.cls`; the old log reclassified with the old binary, `out/x1000.pre1209.log.cls`):

| Site | Before | Now | Change |
|---|---|---|---|
| `STATISTIC()` counters (tagged STAT) | 330 | 332 | unchanged |
| STAT lines without line info (`LoadInstruction2` instruction.c:0, `FinishPath` path.c:0; neighbouring lines are all STATISTIC) | 61 | 61 | unchanged |
| `jit.threaded`: `LockJit` jit.c:751 / `UnlockJit` jit.c:757 vs `SysSpawn` syscall.c:576 | 37 | 37 | unchanged |
| `GetMicroOpLength` uop.c:1621-1622 static cache | 2 | 2 | unchanged |
| `RecordJitJump` jit.c:1640 `jj->code = ...` | 12 | 0 | **gone** |
| `dll_init` dll.h:13-14 | 8 | 0 | **gone** |

The two gone sites are both on freshly `Calloc`ed nodes (`NewJitJump`/`NewJitPage`… call
`dll_init` right after `calloc`), i.e. the earlier reports were heap-reuse false races that
50d7da7 removed. No new race sites from the CDSPass change.

Tool problems rechecked:
* Bug 1 (`sched_yield` before the model exists) is **fixed**: `repro/sched_yield.c` exits 0.
  The `HAVE_SCHED_YIELD` config.h edit in build.sh is now unnecessary but harmless (configure
  was not rerun).
* Bug 2 (pthread-key destructors after C11Tester's) **still open**: `repro/keydtor.c` with
  `-x10` now ends with `[BUG] Abort` and rc 139 (it used to SIGSEGV and hang); libunwind
  stays disabled in the blink build.

Remaining: triage of `jit.threaded` and `GetMicroOpLength` (experiment arms); larger workloads.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* Bug 2 (pthread-key destructors after C11Tester's): **FIXED on branch ti46 (5157b33), not yet in lib-next**: `repro/keydtor.c` `-x10` 0/10 buggy with that libmodel. Before (TI-46): `repro/keydtor.c` `-x10`: 10/10 buggy, 6 false `Deadlock detected`, 4 `[BUG] Abort` from `Thread::freeResources` ← `ModelChecker::getNextThread`, plus a race report.
* Bug 3 (no summary when the process dies inside the model): **FIXED (6919b54)**: a null store after a thread gives `[BUG] Segmentation fault` per execution and the summary (3/3).
