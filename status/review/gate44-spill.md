# Gate 44: hybrid step 14c, spill and chain cut (`git diff b61bcc2..scale-spill`, wt-spill)

Commits 004c648 (spilling the prefix script to a file) and 005e775 (cutting chains under -m).

**Verdict: mergeable, with one major on scale to fix or bound soon (M1).** I found no soundness problem in the chain
cut. Every stress program gives the same window counts with the cut on, the cut off and without -m, with
`C11TESTER_MCHECK=1` and in eager mode too. Spilling is robust:
- a failed write is reported honestly;
- the 2 GB cap and the low-room check are reported honestly;
- the files of a killed run are cleaned up by the next run;
- a live run's files are never removed;
- kept states, fork images and windows produce byte-identical replies and scripts with spilling off, at every line
  (`SPILL_AT=1`), and at 100 KB.

M1 is about scale, and this diff turns it from a nuisance into a hazard. Each session state and each window execution
writes its own full copy of the script, and nothing bounds the total. Raising the script limit from about 120 MB to
2 GB lets one cursor move write up to 2 GB into the session directory, which is a tmpfs by default.

M2 predates this diff (it reproduces on b61bcc2), but the chain cut widens it: a session's `trace` and `explain` read
actions that -m has freed.

Reproducers and logs are in `/home/bdemsky/mc/benchmarks/logs/gate44/` (programs, session files and `cmp.sh` in
`repro/`).

## Test results (wt-spill build, CDSPASS=lib-next/libCDSPass.so)
- run.sh, full, 3 shards: **1492 passed, 0 failed** (490 + 533 + 469; regress.{0,1,2}.log).
- fork-replay.sh: **46/46**. With `C11TESTER_SPILL_AT=1`: also 46/46 (fork-replay-spill1.txt).
- window-scripts.sh: **9/9**, also with `SPILL_AT=1`.
- scene-store.py and store-verdicts.py: ok, also with `SPILL_AT=1` (short TMPDIR). Nothing was left in TMPDIR.
- session-, window- and explain- regress files with `SPILL_AT=1`: **357/0**.
- The same files with `C11TESTER_MCHECK=1` and `REGRESS_EXTRA="-m 1 -f 1"`:
  - b61bcc2: 36 failures. wt-spill: 35.
  - The sets are the same except that `window-chain-cut.c` (new in this diff) passes only on wt-spill.
  - No MCHECK hits on either build (reg-m-base.log, reg-m-new.log).
- Window oracle, with `ORACLE_WINDOW_OPTS='-m 1 -f 1'` and `C11TESTER_MCHECK=1`:

| suite | windows | failed | skipped | other |
|---|---|---|---|---|
| --fork-replay | 201 | 10 | 3 | 2049 scripts fork = replay |
| --fork-replay, eager | 201 | 10 | 3 | same as lazy |
| --park | 331 | 0 | 0 | |
| --fd | 90 | 0 | 0 | |
| --threads | 301 | 0 | 0 | 21 with an S-cut loss |

  The 10 failures are all mp3.c (TI-34, pre-existing). They are the same set the author logged for b61bcc2 under -m
  (`logs/spill/or-base-m-fork-replay`).
- GenMC corpus, b61bcc2 (lib-next) vs wt-spill on the same binary (`logs/gate44/corpus/`), gate41's method extended:
  - comparisons: `-g` counts; fixed-seed randomized execution (`--seed 3 -x 20 --trace-hash`); fixed-seed randomized execution with
    `-m 2 -f 1 --seed 5 -x 20 --trace-hash`;
  - result: **0 DIFF** in all three: 354 SAME for both randomized execution comparisons, 322 SAME for `-g`; 54 programs do not
    build and 19/19/51 are empty or time out at 30 s, on both builds.
- Random mutex programs from gate41's generator (`logs/gate44/gen/`): gate41's `one.sh` on g0–g149, comparing no -m,
  -m with MCHECK, and eager.
  - All 150 finished: 0 MCHECK, 0 LE, 0 MLE.
  - 15 "M" diffs (no -m vs -m, in g21, g27, g34, g53, g67, g70, g72, g81, g90, g111, g123 and g140). Every one
    reproduces identically on b61bcc2 (`gen/base-check.txt`).
- Scale, which confirms the author's numbers. Peak RSS does not include the spill file, which sits in tmpfs:

| program | 10^6 | 3x10^6 | 10^7 | spill file at 10^7 |
|---|---|---|---|---|
| scale-prefix | 2.7 s, 142 MB | 8.7 s, 211 MB | 26.6 s, 446 MB | about 1 GB |
| scale-mutex | 0.9 s, 64 MB | 3.7 s, 189 MB | 9.4 s, 189 MB | about 610 MB |

  Time grows linearly. I found nothing quadratic, either in these measurements or in reading the code.

## Majors

### M1 (scale; enabled by this diff, partly pre-existing): every session state and window execution writes the whole script again, with no bound on the total
A session writes a full copy of the script for every state (`s<N>.scr`, one per cursor move) and for every window
execution (`w<W>-<K>.scr`). Each copy holds the prefix's spilled steps (`writeTo`, which copies the spill file).
Nothing bounds the total:
- the 256 MB-free check runs only in `Recorder::spill()`, not in `writeTo`;
- the 2 GB cap is per execution.

Before this diff, a session's record was capped near a quarter of the heap's room, so about 120 MB a script. With -m
and spilling, it may reach 2 GB. The session directory defaults to `/tmp/c11tester-session-*`, which is a tmpfs here,
and so is RAM shared with the other agents.

Measured on scale-mutex.c at 10^6 actions (59.5 MB of script), with `-m 1000 -f 100000`:
- 5 × `step` wrote 6 × 59.5 MB = 341 MB (`repro/st.session`);
- `window budget=20` followed by `explore` (10 executions) wrote 625 MB (`repro/w.session`).

At the 10^7 actions the commit message advertises, each cursor move or window execution writes about 0.6 to 1 GB. A
100-execution explore would write 60 to 100 GB into /tmp. The agent-driven sessions of the hybrid vision issue many
cursor moves.

Reproducer:
```
BIG_ACTIONS=1000000 C11TESTER='--session-file=st.session --session-dir=sd -m 1000 -f 100000' ./scale-mutex.exe; du -sh sd
```
where `st.session` is:
```
c11tester-session 1
seed 0x7
epoch 1000000000000:1000000000000
run_until at=scale-mutex.c:28 max=3000000
step
step
step
step
step
```
Possible fixes:
- share the prefix: hard-link the spill file and write only the suffix, with the scripts naming a shared prefix file;
- or write state and window-execution scripts lazily (for `record`, `continue`, `trace`, a replay);
- at the least, check the directory's free room before `writeTo` (the same 256 MB rule) and refuse honestly.

A related constraint: replaying a long state that was not kept (`restore`, `trace`) parses its script into the model
heap (`parseFile` needs the file's size plus 8 MB of room). A session's 1 to 2 GB heap therefore cannot `restore` a
state of about 10^7 steps except from a kept process. The error is honest.

### M2 (pre-existing on b61bcc2; widened by 005e775): a session's `trace` and `explain` read actions that -m freed
`trace.cc` records `ActRec{a = ModelAction*}` for each action as it runs (`trace_action`). `build()` then looks each
event up with `act_rec()`, a binary search that calls `acts[m].a->get_seq_number()`, and that pointer may be an action
-m has deleted. `trace_mem` does the same with `acts[nacts-1].a`. MCHECK masks the bug, because it keeps freed actions.

The symptom: under -m, a session's `trace` loses each event's site and function. With `C11TESTER_MCHECK=1` they come
back. b61bcc2 does the same on the atomic-only scale-prefix.c. The chain cut now frees every old lock, unlock and
condition-variable action, so lock-heavy programs hit it too. Under -m the trace's `[T.k]` labels are also renumbered
over the kept actions, so they no longer match the script's names. That is pre-existing for atomics, and the cut extends
it to locks.

Reproducer (`repro/t.session`: `run_until end`, then `trace max=12 format=text`):
```
BIG_ACTIONS=40000 C11TESTER='--session-file=t.session -m 100 -f 1000' ./scale-mutex.exe   # sites missing
C11TESTER_MCHECK=1 BIG_ACTIONS=40000 C11TESTER='--session-file=t.session -m 100 -f 1000' ./scale-mutex.exe   # sites present
```
Fix: copy into the `ActRec` the fields `build()` needs (seq, position), or drop the records of collected actions in
`free_collected`. File it as a TI if it is not fixed here.

## Chain-cut soundness: what I checked (no majors)
Stress programs are in `repro/`. `cmp.sh` runs each `--window-at` and seed four ways and compares the window
lines and TruSt counts:
- no -m;
- `-m 1 -f 1` with `C11TESTER_CHAIN_CUT=0` and MCHECK;
- `-m 1 -f 1` with the cut on and MCHECK;
- the same, with eager adoption.

All agree on 2 to 3 seeds each, and the cut does free events in every one (`res2.txt`):

| program | what it holds across the cut | prefix events, cut off → on |
|---|---|---|
| a-cvtimed | a far-deadline `pthread_cond_timedwait` waiter blocked across the cut | 545 → 193 |
| b-requeue | FUTEX_REQUEUE fa→fb with the waiters still queued at the window | 793 → 254 |
| c-sem0 | a `sem_wait` blocked at count 0, plus trywaits | 552 → 373 |
| d-held | a mutex held across the cut, with 8 failed trylocks | 832 → 653 |
| e-recursive | a recursive mutex locked twice and an errorcheck mutex (EDEADLK) held across the cut | 838 → 659 |
| g-spin | trylock spinning (20 tries) against a holder | 845 → 666 |
| h-cvtimeout | 6 expired timed waits (the timeout path), then a timed waiter in the window | 569 → 340 |
| i-requeue2 | a requeue whose waiters are consumed, more activity, then a second requeue pending across the window | 1099 → 544 |
| f-many | 66 joined threads, then futex and condition-variable waiters with tids at or above 64 | see below |

f-many gives "TruSt: internal error: a futex wake of the prefix woke a thread with a runtime id over 63" identically
on b61bcc2, without -m. That limit is pre-existing.

What I found by reading the code:
- Recursive and errorcheck mutexes: only the outermost lock and unlock are actions (`mutex.cc`), so the count is not
  in the chain. `last_lock` is reset only for a freed lock. While a mutex is held, its latest chain write is the
  holder's lock, so the head is at or before it and `last_lock` is never freed while held.
- Semaphores use `last_w`, which is always at or after the head. A failed trylock's rf is pinned.
- Barriers, rwlocks and pthread_once are atomics (`pthread.cc`, `cds_atomic_*`), not chains.
- "Every live thread has seen":
  - `computeMinimalCV` takes the minimum over every non-complete thread, blocked or sleeping ones included, so a
    blocked or parked thread holds the cut back;
  - a thread created later inherits its creator's clock, which is past the head;
  - window threads cannot read below the head (CoWR).
- Explain and trace: the head's rewritten rf is invisible to scripts (they were recorded before the cut), to trace
  hashes (computed as the run goes) and to `trace` (it reads rf only for `is_read()` actions).
- tid ≥ 64: a `Q_MOVE` with `qwoken_beyond` marks its chain unknown for good, as does a `Q_ADD` with no operand, so
  that chain is never cut again. This is safe, but -m then does not bound it (constraint C3).
- No collection runs in window executions (`trust_mode()` returns early), so TrustDriver's pointers are safe.

## Spill robustness: what I checked
- Disk full in the middle of a spill: I simulated it with `ulimit -f 2000` and SIGXFSZ ignored, so the write fails with
  EFBIG. The run prints `script failed: cannot spill the script ...: File too large`, names the spill file, and says
  `C11TESTER_SPILL=0`/TMPDIR would help. The window still runs and says exhaustive; the exit status is 3.
- A TMPDIR that does not exist: the same honest message.
- `C11TESTER_SPILL_MAX_MB=1` with -m: `execution 1 cut off as too long ... (its spilled script passed 1 MB ...)`, and
  then `window: never opened (1 execution cut off as too long ...)`. The cut-off is reported honestly.
- Concurrent runs in one TMPDIR:
  - a live run's file survived another run's stale scan;
  - a fake file for a dead pid was removed;
  - pid 1's file was skipped (EPERM);
  - after `kill -9` of a run's root, its 155 MB file stayed until the next spilling run removed it.

  PID reuse can only make a stale file live longer; it can never delete a live run's file. A pid cannot be reused while
  its run lives, and the run's first process is the snapshot parent, which lives for the whole run. A persistent
  session's server is a double-forked grandchild, so the first process stays.
- Kept states, fork images and window ends:
  - a session (`repro/s.session`, 40k steps, `--keep-states=3`, -m) with restores via kept processes and via replay,
    a window, `explore`, `continue`, `record`, `trace` and `state`;
  - every reply, every `record`ed script and the session directory's listing are identical with `C11TESTER_SPILL=0`,
    `SPILL_AT=1` and `SPILL_AT=100000`, and no spill file is left behind.

  From reading the code:
  - a resumed kept process reads its slot's own link;
  - the live process only appends past a kept state's length;
  - probes that spill write only past the cursor's length;
  - a window's cleanup removes only nested levels;
  - a kept state's file is removed only on eviction, and a resumed slot's file stays until the slot is reused.
- Hard links across filesystems cannot happen: the level files and keep links share one directory. On a filesystem
  without hard links, each kept state copies (minor m3).
- Inodes: at most NEST_MAX+1 = 4 level files per run. Keep files are hard links, so they add no inode, except when
  the copy fallback is used.

## Minors
- m1: When a run's root is killed (`timeout -s KILL`, which the harnesses use), its spill file (up to 2 GB) stays in
  TMPDIR, often a tmpfs, until some later run spills in that directory. A killed session never cleans up its own
  session directory either.
- m2: The doc's 10^7 memory figures (446 MB, 189 MB) are RSS and leave out the spill file, about 0.6 to 1 GB in
  `/tmp`, which is tmpfs and so RAM. Worth saying in doc/windows.md "Scale".
- m3: On a filesystem without hard links, `spillKeep` copies the whole spill file once per kept state: up to 64 × 2 GB,
  with no room check.
- m4: `script_spill_cleanup(0)` stops at the first missing keep slot at or past 64. With `--keep-states` above 64 and
  a gap (a state kept before anything spilled, or an evicted slot), later slots' links leak until the next run's
  stale scan.
- m5: In a window execution, a spill error is set in the child only (`failed`), so each later window execution retries
  and prints the error again (noisy, but honest).
- m6: The stale scan (`kill(pid, 0)` = ESRCH) would remove the files of a live run in another PID namespace that shares
  the directory, such as a container sharing /tmp or a session directory.
- m7: `cmd_record` with `script_copy_file` leaves a partial FILE when the copy fails (it still replies with an error).
- m8: A window execution that itself spills (more than 4 MB of its own steps) first copies the whole inherited prefix
  file into its level's file, up to 2 GB per such execution.

## Constraints
- C1: A condition variable's or futex queue's chain is cut only at a point where its queue is empty and every live
  thread has seen the write.
  - A thread that never synchronizes, or a waiter that never leaves, holds every chain back, as it already holds back
    -m for atomics.
  - In a 3-worker pool (`repro/pool.c`), the cut still bounds the prefix: 113k events against 451k without the cut at
    240k actions.
- C2: Under -m, `trace` shows only the kept events (pre-existing for atomics; see M2).
- C3: The tid ≥ 64 rule: after a requeue that moves such a thread, the chain is never cut, so it grows as before. Wakes
  of such threads in a window's prefix already fail as an internal error on b61bcc2 (f-many.c).
- C4: Spilled scripts live in the session directory or `$TMPDIR`, by default `/tmp`, a tmpfs here. Spilling moves the
  script out of the 8 GB address space, not out of RAM.
