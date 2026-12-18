# Gate 35: hangs-fix (TI-3/12 randomized execution cut-off, TI-18 _exit/_Exit/quick_exit, TI-20 unwinder GOT, TI-19 tests)

Diff reviewed: wt-hangs `hangs-fix` af290e9 on next c10acf4 (`git diff c10acf4..hangs-fix`), using the
libmodel.so built in wt-hangs (copied to scratch `lib-hangs/`). The base is lib-next (c10acf4).

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate35/`
- `repro/` holds the reproducers: `exc.cc`, `kids.c`, `qe.c`, `early.c`, `mix.c` + `drive.py`, `wm.c`, `dkr` (docker
  runner, `ulimit -v 8000000` inside), `hal.sh`.
- `bench/` holds the benchmark logs. `reg/` holds the run.sh, fork-replay and window-scripts outputs.
  `det/` holds the determinism comparison.

**Verdict: two majors.**
- **M1:** the cut-off reports legitimate executions of real benchmarks as BUGGY "possible livelock", through both
  triggers (-B and --random-mem).
- **M2:** `_exit` in a raw `clone()` child (no CLONE_THREAD) now runs the model's thread-exit path in the child.
  Base handled this correctly.

TI-20's GOT patching is sound for the cooperative single-kernel-thread model and has only minor edge cases. TI-18
behaves correctly for fork, vfork, posix_spawn, system and popen. Everything else matched the author's claims.

## Suites (all as the author claims)

| Run | Result |
|---|---|
| run.sh, CDSPASS=lib-next/libCDSPass.so, in 4 parallel chunks | **1276 passed, 0 failed** |
| fork-replay.sh | 42 passed, 0 failed |
| window-scripts.sh | 5 passed, 0 failed |
| Fixed-seed randomized execution determinism, 10 regress programs (`-x20 --seed 7 --record r%d.scr --trace-hash`), new vs base | Scripts identical apart from the build id, epoch and `libmodel+0x…` comment offsets; trace hashes identical |
| -g counts on the same 10 programs | identical |
| Session after each new outcome (too-long, `_exit`), through c11t (`c11t.start` persistent session, `attach`, `explain`, `replay`, `restore`, `random`, `step`, `window`, `explore`) | all usable. explain gives `"kind":"livelock"` with thread and site. Replaying the too-long script ends buggy and does not diverge. After `restore 0`, randomized execution goes on. |
| TI-19 in a model thread (dup2 onto 3..1023, closefrom, close_range; `mix.c`) in randomized execution and a session | fine |

## Majors

### M1: the randomized execution cut-off reports legitimate long executions of real programs as bugs

Action counts of normal, bug-free executions, measured with `--trace-hash` under `ulimit -v 8000000` (base completes
all of these, bug-free):

| Program (unmodified upstream test unless noted) | Actions per execution | Base | New (defaults) |
|---|---|---|---|
| Halide `async_parallel` | **7,112,133** (10 s) | 3/3 complete, "Success!" | **3/3 BUGGY**: "Execution too long: over 5000000 actions (possible livelock)" |
| Halide `variable_num_threads` | **≥7,173,493** | (status/halide.md: >300 s, then timeout) | **BUGGY** at 5M after 5.7 s |
| RocksDB `DBFlushTest.StatisticsGarbageBasic` | **2,022,794** (5.5 s) | complete, test OK | **BUGGY** after 2.5 s, cut by **--random-mem** at 773,120 actions ("heap grew past 3460 MB") |
| RocksDB `ConcurrentlyDisabledWAL/0` (reduced) | 632,000 | complete | complete (but 63% of the session bound) |
| Halide `lost_wakeup100` (reduced) | 572,196 | complete | complete |

Reproducers (scratch `repro/hal.sh` and `repro/dkr`, inside docker c11bench with `ulimit -v 8000000`):
```
LD_LIBRARY_PATH=$S/lib-hangs C11TESTER="-v1 -x3 --seed 1" scripts/halide/bin/async_parallel      # 3 buggy
LD_LIBRARY_PATH=lib-next     C11TESTER="-v1 -x3 --seed 1" scripts/halide/bin/async_parallel      # 3 complete
cd src/rocksdb/build-c11; LD_PRELOAD=scripts/rocksdb/munmap_shim.so TEST_TMPDIR=<tmp> \
  LD_LIBRARY_PATH=$S/lib-hangs C11TESTER="-v1 -x1 --seed 1" ./db_flush_test --gtest_filter=DBFlushTest.StatisticsGarbageBasic
  # "cut off after 773120 actions: the model's heap grew past 3460 MB"; with --random-mem 0 it completes (2.02M actions)
```

Analysis:
- **-B 5,000,000 is about 7 s of execution.** Real tests exceed it: two Halide tests out of five tried.
  - The session default of 1,000,000 is lower still. RocksDB's 2.0M-action test is cut in every session, and a
    reduced RocksDB case is already at 0.63M.
- **--random-mem fires at half the headroom, by design.** The process could still grow twice as far.
  - On RocksDB it fired at 3.46 GB, while base finished the same execution within the same 8 GB limit.
  - Under ulimit -v, "half of what the limit leaves" therefore turns a successful run into a reported bug.
  - Without ulimit, the default is RAM/4 (61 GB here). `sysconf(_SC_PHYS_PAGES)` sees the host's RAM, not a cgroup
    limit. The benchmark harnesses run in 16/32 GB docker containers, so there the container is OOM-killed first.
    That is the TI-3 situation, and it still gives no report.
- **The shared-heap rule (a third of the free room).** I could not make it fire early in a session.
  - I tried 6×50 randomized runs with C11TESTER_HEAP_MB=64, and 2×3 runs of executions of about 120k actions (`wm.c`
    M=40000). All completed on new and base.
  - Plain randomized execution with `--record` of a 7.1M-action execution was not cut (new and base: complete; a 440 MB script).
  - The author's caveat still holds by construction: the threshold is a third of what is free at execution start, so
    a session whose shared heap has filled up cuts every execution after the first 1024-action check.
  - Same verdict as the others: it must not produce a "bug".
- **"Possible livelock" is a claim the tool cannot back.** The report lists where each thread is. Nothing checks
  that the threads stopped making progress. async_parallel's threads were finishing work.

**Recommendation:**
1. **Make the cut-off a distinct non-bug outcome, `too-long`, like -g's bound-cut "blocked".**
   - Print it prominently and count it in the summary ("Number of executions cut off as too long: N").
   - Do not count it as buggy, do not make it the run's bug exit status, and do not report it as `[BUG]` or
     "livelock".
   - Report it as a bug only when there is evidence of no progress. For example, over the last window of K actions
     (say 64k):
     - every enabled thread repeats the same loop: the same positions, the same values read;
     - or the trace-hash of successive windows repeats;
     - or no thread performed a store that changed a value.
     That gives a real "livelock" kind; otherwise use `too-long`.
   - In sessions, `random` groups and `explain` should show `outcome:"too-long"`, not `buggy`. The script's `too-long N`
     line and its replay can stay as they are.
2. **Defaults:**
   - **-B:** at least 50M in plain randomized execution. Better, 0 (off) unless a memory trigger needs a backstop. Executions of
     7M actions occur in unmodified tests.
   - **-B in sessions:** size the session bound from the shared heap (about 110 B per step) rather than a fixed 1M,
     and report "too-long (session record limit)", not a bug.
   - **--random-mem:** keep the memory trigger as the main runaway guard, but set it near the real limit, not at half
     of it.
     - For example, the headroom minus a fixed reserve (512 MB) for reporting.
     - Also bound it by the cgroup limit (`/sys/fs/cgroup/memory.max` less current use), so the docker-capped harness
       runs (TI-3's setting) actually get the report.
   - **Shared-heap rule:** measure it against the heap's total free space plus what this execution has used, not a
     third of the free room at execution start.
   - The shared-heap rule and --random-mem then guard against crashes. They do not decide bugs.

### M2: `_exit` in a raw clone() child runs the model in the child (regression)

`in_model_thread` decides by `model_forked_child`. Only the `fork`/`vfork` wrappers set that flag (pipe.cc). The
`clone` wrapper does not, and neither does `syscall(SYS_clone)`. A cloned child that calls `_exit` or `_Exit` (the
usual "exec failed → `_exit(127)`" pattern) is therefore taken for a model thread and calls
`model->thread_called_exit()` inside the child.

Reproducer: `repro/kids.c`, MODE=2 and MODE=3, `C11TESTER='-x3 -v1'`, new vs base:
- **`clone(fn, stk, SIGCHLD)` where fn calls `_exit(5)`:**
  - Base: the parent sees "exit 5" 3 times; 3 executions.
  - New: the child prints "thread 2 called _exit with status 5: the execution ends there" and carries on as a second
    copy of the execution. The parent sees exit status **0**.
  - Run totals: "complete, bug-free executions: 3" and also "**4**", with a spurious data race report.
- **`clone(fn, stk, CLONE_VM|CLONE_VFORK|SIGCHLD)` where fn tries execl and then calls `_exit(6)`:**
  - Base: correct.
  - New: the child runs the model's exit path in the parent's address space, and the run ends with "**execution
    process … exited with status 139; run aborted**".

Unaffected:
- fork+`_exit`/`_Exit`/`quick_exit`, and vfork+exec-fail+`_exit`: modes 0, 1, 7, 8.
- posix_spawn, system() and popen(): modes 4–6. glibc's children call its internal `_exit`.
- Daemonisation (the parent's `_exit` after fork) now ends the execution instead of the process. That is consistent
  with TI-18.

Fix: in `_exit`/`_Exit`/`quick_exit`, treat the caller as a model thread only if it is the model process's own
kernel thread. Compare `syscall(SYS_gettid)` with the tid saved when the model starts, so the check does not depend on
the process's memory (a CLONE_VM child shares the parent's). Otherwise call exit_group.

## TI-20 (GOT patching): analysis, no major

- **Other kernel threads:**
  - libmodel creates no real threads: its clones are processes; the session server is a separate process.
  - The program's pthread_create is interposed, so while `model_unwinder_own(1)` is in effect only the model's one
    kernel thread runs.
  - A kernel thread the program creates without the interposer (raw `clone(CLONE_THREAD)`) would, during the
    window, call libmodel's correct str*/mem* instead of its own. That is harmless.
- **Signal handlers:** a program handler that runs during the window (e.g. a SIGPROF profiler calling backtrace())
  gets libmodel's functions. Semantically the same, so harmless.
- **Exceptions in flight (test `repro/exc.cc`):**
  - Setup: 4 threads, the program's own instrumented memcpy/memset/strlen, `std::runtime_error`/`int` throws through
    destructors, a racy plain global written by every thread, and a racy counter inside the program's memcpy. Races
    are therefore reported from inside libgcc's unwinder during the program's own throw, so the patch nests within
    a live `_Unwind_RaiseException`.
  - Randomized execution `-x20`, two seeds: all 24 catches correct in every execution, races reported, no crash.
  - -g: the race is reported as a bug.
  - Session (randomized execution, explain race, randomized execution): 0 expectations failed. Same results as base.
- **RELRO:** this host's libgcc_s (glibc 2.43, Ubuntu) has partial RELRO. Its JUMP_SLOTs (0x2d068…) lie past
  RELRO's end (0x2d000), so no mprotect is done. Edge cases (minor m1):
  - With BIND_NOW and a RELRO end that is not page-aligned (lld < 18), the slot's page is the partly protected one.
    Restoring it to PROT_READ would make libgcc_s's .data/.bss read-only.
  - mprotect failures are ignored, so the write then faults.
- **longjmp or a crash inside the window:**
  - A fault during the unwind goes to `mprot_handle_pf`. `inside_model` is set, so it calls `_exit`: the execution's
    process ends and the next execution forks from a clean snapshot.
  - Under -G, which parks the thread and goes on, `depth` stays at 1. The slots then stay patched (harmless) and a
    RELRO page stays writable.
- **glibc versions:** `strerrordesc_np` needs glibc ≥ 2.32 (minor m2). The relocation types are x86-64 only, which
  is fine for now.

## Minors (one line each)

- m1: `got_protect` restores PROT_READ on the slot's whole page, which is wrong if that page was not fully in
  RELRO (a non-page-aligned RELRO end). It also ignores mprotect errors. Record the page's original protection, or
  skip pages past ALIGN_DOWN(relro_end).
- m2: `__wrap_strerror` uses `strerrordesc_np` (glibc ≥ 2.32): libmodel no longer builds against older glibc.
- m3: `at_quick_exit` handlers registered before the model starts (`qe.c`: `at_quick_exit(h0)` in main before
  pthread_create) never run on a model thread's `quick_exit`. Handlers registered in threads do run.
- m4: a program's `_exit(N)`/`quick_exit(N)` after its threads are joined now gives a run exit status of 0. Base gave
  N, though only through "run aborted". The status is printed only if it is non-zero or with -v. Harnesses that
  check the exit status lose it.
- m5: in a session, Halide `lost_wakeup100` (572k actions, fine in plain randomized execution) dies with "out of memory for the
  model's snapshotted heap (16 more bytes)" and the session aborts.
  - Same on base, but --random-mem (even `--random-mem 1000`) does not catch it: the address space goes outside the
    snapshotted heap.
  - So TI-12's "a report instead of an OOM" does not hold in sessions.
- m6: the --random-mem default ignores cgroup memory limits (see M1). In the docker-capped harnesses, TI-3's runaway is
  still OOM-killed with no report.
- m7: the report's thread list shows "(no source position)" for live std::thread threads (RocksDB T2/T3). The
  `site` in session groups omits threads that called `_exit` (`T1@- T2@mix.c:10`).
- m8: replaying the 7.1M-action async_parallel script on new diverges at step 33304 ("18.948 is not a candidate").
  Base cannot even load the script (shared-heap OOM), so this is not attributable to this diff. It is a replay
  fidelity data point for the TI-24..27 family.

## Constraints

- **The ulimit rule excludes some benchmarks:**
  - ArangoDB (both test binaries) dies at start on base and new: non-snapshotted heap OOM by default; snapshotted
    heap OOM with C11TESTER_HEAP_MB=1024.
  - V8 (Oilpan CagedHeap reservation) cannot run under `ulimit -v 8000000` at all.
  - TI-3 (ArangoDB ping_pong) could therefore not be re-run.
  - V8's binary has RPATH=lib-next, so testing it needs `LD_PRELOAD` of the new libmodel.
- **writer.c is quadratic in randomized execution, but this is old, not new.** Variant `wm.c` (main does M relaxed loads while a
  writer stores until stopped):

  | M | actions | new | lib-next | lib-base / c11tester f318dc2 |
  |---|---|---|---|---|
  | 10,000 | 29k | 1.09 s | 1.10 s | ~1.0 s per execution |
  | 20,000 | 59k | 5.33 s | 5.37 s | ~5.5 s per execution |

  Hashes are identical between new and lib-next. Each read's may-read-from set grows with the number of unordered
  stores. This predates this diff and the hybrid work.
- No other performance problem of 10x or more, and nothing else quadratic, in this diff: the regress, fork-replay
  and window wall times are in line with base.
