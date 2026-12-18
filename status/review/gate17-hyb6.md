# Gate 17: hyb6-fork (hybrid step 6, nested fork snapshots)

Reviewed `git diff ae50773..hyb6-fork` (affeb80, 94d988c, f3df535, 20f487d, 050824f) in
/home/bdemsky/mc/benchmarks/wt-hyb6.

* **Setup.** I used the worktree's libmodel.so (`make -q`: up to date) and
  CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so.  The baseline was
  lib-next/libmodel.so.  Every run had `ulimit -v 8000000` and `timeout -s KILL`, except where a
  lower limit is the point of the test.
* **Scratch files.** /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate17/
  * `p*.c`, `p*.cc`: the probe programs;
  * `cmp.sh`: compares a fork run with a `--window-replay` run, output normalized;
  * `scmp.sh`: the same for a session (transcript and session directory);
  * `killtest.py`, `disc.py`: process hygiene;
  * `bench.sh`, `perf2.sh`: benchmarks and timings;
  * `out/`, `bench/`: the outputs.

**Verdict: 3 majors.**
1. Program files that are open across the window cut share their offset among window executions,
   which gives false bugs.
2. After `random` or `explore`, a session's cursor resumes with the offsets its children moved
   (stdin and others), which gives false bugs at the cursor.
3. The 1 GB model heap reservation makes plain randomized execution hang, or crash silently, where the baseline
   worked or gave a clear error.

Everything I asked of the raw clone held up:
* glibc's state after the clone;
* abort and raise, signals, atfork handlers;
* fork, vfork, posix_spawn and popen inside a window;
* stdio and malloc around the cut;
* C++ containers and `thread_local`;
* more than 8 threads, and a window opened in execution k > 1.

In all of these, fork and replay gave byte-identical output.

## What was checked

* **Regression suite.** `test/regress/run.sh` in full: **758 passed, 0 failed**, which matches the
  author's count.
* **Fork against replay, the author's harnesses.**
  * `test/hybrid/fork-replay.sh`: 4/4 sessions are identical.
  * `test/trust/window-oracle.py --fork-replay`: 150 windows, and 1537 window-execution scripts are
    identical; 0 failed.
* **Raw clone under glibc** (each run compared with `cmp.sh`: `-v1` output and counts must be
  byte-identical between fork and `--window-replay`, cut at two or more points):
  * **malloc and printf** (`p1-malloc.c`): 4 threads with mixed small and large (200 KB,
    mmap-threshold) malloc and free around the cut, and printf from every thread.  Identical at
    cuts 5, 30 and 60.
  * **abort, raise and pthread_kill** (`p2-abort.c`, modes 0-6): `abort()`, `raise(SIGUSR1)` with a
    handler, `pthread_kill` of another thread and of itself, `raise(SIGSEGV)`, a NULL store and
    `pthread_setname_np`, all inside window executions.  Identical; the only difference is minor 4.
    * The stale `pd->tid` question does not arise on glibc 2.43.  pthread_kill of self uses the
      kernel's `gettid`, and abort and raise go through it.
  * **fork-family calls and atfork** (`p3-fork.c`): `pthread_atfork` handlers, then a native
    `fork`, `vfork`, `posix_spawn` and `popen` inside window executions.  Identical, including the
    handler counts:
    * the program's atfork handlers run once per program fork, in both modes;
    * the window's clone runs none, and neither does replay (pipe.cc's interception).
* **Equivalence on programs the author did not test.**
  * **C++** (`p4b-cxx.cc`):
    * 12 workers, each creating an inner `std::thread` (24 threads);
    * `std::vector<std::string>`, `std::map<int, std::vector<int>>` and a published `new`'d map,
      all built in the prefix and used in the window;
    * `thread_local` objects with destructors, and `shared_ptr` captured by lambdas.

    Identical at cuts 10, 40 and 120, with 1308 `thread_local` destructor lines in the window
    children.  The cut at 120 opened in **execution 10** (k > 1 under `-x`): identical.  (A
    `std::mutex` in the prefix gets the window refused, as documented; that refusal path, fork then
    leave, ran 10 times cleanly.)
  * **stdin within one window** (`p7-stdin.c`): reads of stdin and of an `O_RDONLY` file opened in
    the prefix are identical.
  * **Sessions** (`scmp.sh`, `s1.session`, 25 commands):
    * mixes step, randomized execution, window and explore (twice, resumed), continue, restore, `random stop` and
      error paths;
    * run on `p1`, `p4b` and `p2m0` (abort);
    * transcripts and session directories (124 and 125 scripts) are identical.
  * **Depth 3 cannot be reached** (constraint 2), so I could not test it.
* **Process hygiene** (`killtest.py`, `disc.py`; p4b with `--window 40`).  I sent SIGKILL and SIGSEGV
  to each of P0, W and a window child: **no leftover processes in any case**.
  * Killing W or a child: P0 reports the death and exits 137/139.
  * Killing P0: the PDEATHSIG chain takes down W and its child.
  * A session client that disconnects in the middle of `explore`: W keeps exploring (constraint 3).
    A kill -9 of W then cleans up the whole tree.
* **Plain randomized execution, unchanged behaviour.** The pcsx2 harnesses (mtgs, mtvu, threadedfilereader) and
  the shadps4 harnesses (pthread, audioout, font) ran `-x200 --seed 7` under both libraries.
  * The output is identical apart from library paths in backtraces.
  * Peak RSS is identical: 29.5-34 MB, both libraries.
  * `-x2000` of p1 with `C11TESTER_HEAP_MB=64` does not run out: the shared heap does not grow
    across executions.
* **Speed**: see the table at the end.

## Majors

### M1. Files open across the cut share one offset among all window executions: false bugs

Window executions are forked from W, so a descriptor the program opened between the run's snapshot
and the cut refers to one open file description in W and in every child.  `save_input_offsets(L)`
covers only read-only regular files; written and read-write files are not restored.  Each window
execution therefore starts at the offset where the previous one stopped.  Under replay, each
execution re-opens the file (`O_TRUNC`) and starts fresh.  Writes and appends also accumulate in the
file.

Reproducer: `p6-file.c` in the scratch directory.
* t0 is created first, then main opens `p6.tmp` (`O_RDWR|O_CREAT|O_TRUNC`) and writes "hdr".
* t1 writes one byte inside the window, and main asserts `lseek(fd,0,SEEK_CUR) == 4`.

```
C11TESTER='-v1 --seed 1 --window 3'                 -> size=5 off=5, [BUG] assertion at p6-file.c:29, buggy 1
C11TESTER='-v1 --seed 1 --window 3 --window-replay' -> size=4 off=4 in every execution, buggy 0
```

The same happens with `--window 6` and `--window 9`.  This is a false positive that the native
program cannot hit.  Its saved script ("execution 2's script ... replay it") replays as complete.
* The same mechanism affects a read-write file that is read after the cut, a log file, and any file
  opened in the prefix that a window execution writes.
* Plain randomized execution had the same issue only for files opened before the first `pthread_create`.  With
  forking, it now covers every file the prefix opens.

**Fix.** At nest time, record the offset (and size) of every regular-file descriptor, not only the
read-only ones, and restore them for each child.  Alternatively, document that window executions
share open files.  The size cannot be restored for appends without truncation, which is risky for
files the program does not own.

### M2. A session's cursor resumes with the descriptor offsets its randomized execution or explore children moved

`nest_loop`'s resume path restores the output file (`model_output_reset(L,false)`) and the timer.
It does not call `restore_input_offsets(L)`, so the cursor process goes on with stdin, or any saved
file, wherever the last child left it.  Under `--window-replay`, the cursor re-runs from the
snapshot with the offsets restored.

Reproducer: `p8-stdin.c` and `s2.session`, with stdin from `in.txt` (`seq 1000 2000`).
* main reads 2 bytes after the first `pthread_create`.
* t1 reads 4 bytes and asserts that they are `"00\n1"`.
* The session runs `step 3; random 3; run_until end`.

```
fork:   {"cmd":"run_until","state":2,"step":15,"ended":true,"outcome":"buggy","bug":"Program has hit assertion in file p8-stdin.c at line 13"}
replay: {"cmd":"run_until","state":2,"step":18,"ended":false,"reached":true}
```

After the fork run, the session state and the scripts disagree with what a replay of the same
session gives.  The fix is one line: call `restore_input_offsets(L)` before `setcontext` on resume.
If M1 is fixed by widening the saved set, the same call covers it.

### M3. The 1 GB reservation (affeb80) makes plain randomized execution hang or crash silently where the baseline ran

`createSharedMemory` now reserves 1 GB + 20 MB.  `MAP_NORESERVE` does not help under `ulimit -v`:
`RLIMIT_AS` counts virtual size.  Every run, plain randomized execution and `-g` included, has about 830 MB
less address space.  Two unchecked failures then turn the shortage into a hang or a silent crash.

**Under a low `ulimit -v`** (p1, `-x10`):

| ulimit -v | baseline (lib-next) | new |
|---|---|---|
| 1 000 000 | 10 executions, rc 0 | `mmap: Cannot allocate memory`, rc 1 |
| 1 200 000 | 10 executions, rc 0 | **rc 139, no message** |
| 1 500 000 | 10 executions, rc 0 | **hangs** (killed at 60 s) |
| ≥ 1 600 000 | ok | ok |

* At 1.2 GB, `create_mspace` for `model_snapshot_space` returns NULL, and nothing checks it.  gdb:
  `mspace_malloc(msp=0x0)` ← `snapshot_malloc` ← `Scheduler::operator new` ← `ModelChecker::ModelChecker`.
* At 1.5 GB, `real_pthread_create` in `setup_context` (threads.cc:399) fails for lack of address
  space for an 8 MB stack.  Its result is not checked, and the `while (notdone)` loop waits forever
  for the helper's TLS.  gdb shows the execution process in `setup_context` at threads.cc:408,
  100% CPU.

**Under the standard `ulimit -v 8000000`**, a program with many threads (`p5-threads.c`, `NT`
threads all live, `-x2`):

| threads | baseline | new |
|---|---|---|
| 600 | ok | ok |
| 680 | ok | **hangs** (rc 124) |
| 720 | ok | **hangs** |
| 760-1000 | `out of memory for the model's snapshotted heap`, rc 1 | **hangs** |

So the range of programs that run shrinks, and the failure mode changes from a clear error to an
endless spin.  The pcsx2 and shadps4 harnesses and the regression suite are far from the limit and
are unaffected.

**Fix.**
* Check `real_pthread_create` and `create_mspace` and fail with `model_oom`-style messages.  Both
  are pre-existing, but this change now reaches them.
* Size the reservation from `getrlimit(RLIMIT_AS)`: for example, at most a quarter of the limit,
  with a message when `C11TESTER_HEAP_MB` asks for more.  Or reserve 1 GB only when a window or
  session is requested, and the old 200 MB otherwise.

The positive side: affeb80 does fix a real crash.  The baseline's `-g` on bm_atomic (4 × 2000 RMWs)
dies with SIGSEGV in `TrustDriver::beginExecution` after about 13.6 s, which is the private-segment
bug.  The new library keeps running.

## Minors

1. **When W is killed, P0's message names the wrong script.**  P0 says "the script of the execution
   whose process was killed by signal 9: c11tester-window-298.scr", which is a window child's
   script, not W's.  It also leaves `c11tester-window-N.scr` in the cwd without `--record`.
2. **The levels above 1 cannot be reached.**  `window_before_pick` forks only at depth 0, and a
   session's cursor is always at depth 0 when it serves `random` or `explore`.  So `NEST_MAX` 3,
   `OUT_LEVELS` 8, the `mReported` chain and multi-level `child_ended` rollbacks are never executed.
   Either test them with a synthetic nest, or drop them to depth 1.
3. **`out_size` and `out_off` are sized `OUT_LEVELS` 8, while snapshot.cc's levels are 4**
   (`NEST_MAX` + 1).  This is harmless, but the two constants should be one.
4. **A raised `SIGSEGV` or `SIGABRT`-family signal reports "Segmentation fault at 000003E8002459C8".**
   That value is `si_uid` and `si_pid` read as `si_addr` (`si_code` ≤ 0), so it differs between
   fork and replay.  This is pre-existing, but it is the only fork-vs-replay output difference I
   found.
5. **`--window-replay` is listed under testing options, but it is the only safe mode for programs
   affected by M1 and M2.**  Mention it in doc/windows.md as the workaround until those are fixed.
6. **The `ulimit` pre-check in the baseline is stale.**  "error: this executable needs 597 MB of
   address space to start" is printed under a 600 MB limit, but the true need is now about 1.4 GB,
   so limits between 0.6 and 1.6 GB pass the check and then fail as in M3.

## Constraints

1. **Raw clone, kernel-level state that is not carried into children:**
   * the robust-futex list is not re-registered (the program's pthread mutexes are modelled, so only
     robust or PI mutexes the program shares across processes would notice);
   * POSIX timers (`timer_create`), `ITIMER_VIRTUAL` and `ITIMER_PROF` from the prefix are lost in
     the children (only `ITIMER_REAL` is re-armed), whereas replay re-creates them;
   * signals pending in W are not pending in children.

   I found no observable case in the tests above.
2. **Windows cannot be nested in practice** (minor 2): "nested to depth 3 in a session" is not
   reachable, so I tested depth 1 only.
3. **A disconnected session client does not stop a running `explore` or `random`.**  With no budget,
   an explore after the client left ran on, writing about 34 000 scripts into
   `/tmp/c11tester-session-*` in a minute.  After a kill -9, the directory is left behind.  This
   matches replay mode and predates this branch.
4. **Windows on long prefixes need `C11TESTER_HEAP_MB`** (about 3 GB for 10^6 actions, per the docs).
   Under `ulimit -v 8000000` that leaves less than 5 GB for everything else.

## Speed

Plain randomized execution and -g are **within 3%**.  The figures are 7 reps unless noted, median, baseline →
new.

| run | baseline | new | change |
|---|---|---|---|
| bm_atomic `-x50` (gate16's) | 1.13 | 1.13 | 0% |
| ms-queue `-x2000` | 1.53 | 1.55 | +1% |
| treiber-stack `-x2000` | 2.20 | 2.24 | +1.8% |
| rw `-x2000` | 1.96 | 1.98 | +1% |
| seqlock `-x2000` | 1.45 | 1.46 | +0.7% |
| gsc3 `-g` (1536 executions, 10 reps) | 1.77 | 1.785 | +0.8% |
| p1 `-x10000` (1 rep) | 25.65 s, 27.9 MB | 25.83 s, 27.8 MB | +0.7% |
| p4b `-x10000 -m 1000` (collect every 1000; 24 threads; 1 rep) | 73.05 s, 40.8 MB | 70.78 s, 41.1 MB | -3% |
| pcsx2 and shadps4 harnesses `-x200` | 0.38-0.81 s | same ±0.01 s | — |

* Peak RSS is unchanged in long runs.
* bm_atomic `-g` cannot be compared: the baseline crashes at about 13.6 s (the bug affeb80 fixes),
  and the new library runs past 300 s.
* Windows: p4b with `--window 40 --window-budget 500` takes 3.30 s forked against 5.32 s with
  `--window-replay`, with the same counts.
