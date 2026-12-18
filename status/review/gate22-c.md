# Gate 22: agent API step C (choices, kept states, in-place pick)

Diff: `git diff c36d61a..agent-c` in /home/bdemsky/mc/benchmarks/wt-c (41be0db, 24e60b9, 7a53048, 7652c3f).
Baseline: lib-next/libmodel.so (c36d61a). Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate22/
(reproducers in `adv/`, `keep/`, `p/`; drivers `t*.py`, `dfs.py`, `rnd/rand.py`, `rnd/cmp.sh`).

## Verdict

The core machinery is sound. `rf_verdict` leaves randomized execution unchanged, and kept restores and in-place
picks give the same replies as replay over thousands of random commands. Probe and keeper teardown is
clean on quit, on a client kill while idle, and on SIGKILL to P0 or to the runner. **Four majors**
remain:

- M1: `choices` misses an option randomized execution takes (the spurious-wakeup delay).
- M2: the default probe writes to the program's files.
- M3: the default probe can hang the session.
- M4: keepers have no memory budget.

M2 and M3 both come from the default probe running the program's next step for real. Making
`nodefault` the default, in the server or at least in `c11session.py`, removes both until the probe
is fixed.

## Major

### M1. `choices` omits spurious-wakeup delays, and some outcomes need them

`session_probe_bool` reports a wait as two options: `T` (block) and `T spurious=0`. Its own comment
says "one delay stands for them". Randomized execution picks the delay from 0..999999 ns, and that delay orders
the wakeup against other sleepers' deadlines on the virtual clock (usleep, timed waits). So some
executions are reachable only with a delay `choices` never offers.

Reproducer `adv/spdelay.c`: T2 waits on a condvar that nobody signals, then loads x and asserts that
it read 0. T3 runs `usleep(500)` and then stores x=1.
- Randomized execution (`-x 400 --seed 1`): 43 of 400 runs hit the assertion.
- An exhaustive DFS over `choices` (`dfs.py ./spdelay`): 85 executions, **no bug**.
- The same DFS, also trying `spurious=600000` (a label `pick` accepts but `choices` never lists):
  finds the assertion, 20 times.

`choice-check.py` cannot see this: its `key()` rewrites `spurious=N` to `spurious=0`.

Fix: offer one spurious option per delay class. For example, `spurious=0`, plus one just past each
distinct sleeper deadline that falls within 1 ms, labelled with that delay. choice-check should then
compare delay classes, not normalize them away.

### M2. The default probe changes the program's kernel state (file contents)

The default probe (`probe_fork(..., dflt=true)`) runs the step `step` would take. That includes the
thread's user code up to its next action, so its write(2) calls reach the real files. The probe
inherits W's open file descriptions. Offsets are restored afterwards, but the data stays.

Reproducer `p/fwrite.c`: two threads `write()` to an O_APPEND file between atomics. `t4.py` calls
`choices` at each step and then picks a **non-default** option:
```
CHOICES CHANGED FILE 'n' -> 'nA' 2
CHOICES CHANGED FILE 'nA' -> 'nAA' 2
final 'nAAAB'      (the execution itself wrote 'nAB')
```
A non-O_APPEND file keeps whatever the probe wrote past the point where W later writes. The probe is
gated only by `fdm_window_refusal`, the same gate as `random` (which warns once). But `choices` is a
query: the Python client calls it with the default probe on by default, and an LLM or DFS calls it
at every node. `choices nodefault` (the `default=False` client argument) avoids the problem.

Fix: run the default probe only when the program has no writable regular file open (or none written
since the last snapshot). Otherwise compute the default without running user code: the default only
needs the controller's draws.

### M3. The default probe can hang `choices` forever, leaving a spinning orphan

The probe has no time bound. If the step the default would take runs non-terminating user code (no
atomic actions), `choices` never replies. Reproducer `adv/hang.c`:
`if (v == 1) for (;;) __asm__ volatile("");` after a load. `t12.py`: `pick 1;1;1;2;2;3`, then
`choices()` hangs on the first call. Randomized execution would hang only on runs that take that branch, and an
agent that sees the danger can avoid picking it; the probe walks into it at random. After the client
is killed, 5 processes remain (P0, W, the probe spinning at 100% CPU, keepers) until they are killed
by hand.

Fix: bound the default probe (e.g. 2 s of wall time, then SIGKILL it and reply without
`"default"`). Separately, a `quit` or EOF should be noticed while W waits on a nested child.

### M4. Kept states have no memory budget: 64 keepers of a modest program take 37 GB

Every state the cursor reaches is kept, including each `step`. Each keeper holds every page the
runner has dirtied since that keeper's fork. Nothing bounds the total; the default is 64 keepers.

Reproducer `keep/kmem.c`: two threads, each `memset`s a 64 MB buffer between atomic RMWs. `mem.py`
runs 100 `step 1` commands. Total PSS of all the session's processes:

| steps | default (keep 64) | `--keep-states=0` |
|---|---|---|
| 20 | 23 procs, 8.7 GB | 2 procs, 0.6 GB |
| 40 | 43 procs, 20.2 GB | |
| 60 | 63 procs, 31.8 GB | |
| 80/100 | 66 procs, **37.0 GB** | 2 procs, 0.6 GB |
| 100 steps took | 49.4 s | 10.3 s (**4.8x faster**) |

About 580 MB per keeper: 64 MB of data plus the race detector's shadow memory. On a 16 to 32 GB
machine this OOMs. The speed cost of keeping every step is the clone and COW faults; restores pay off
only when they happen. Small programs pay about 1 ms per state (msqueue: 0.83 ms per `step` against
0.04 ms with keep=0).

Fix:
- Budget by memory: sum the keepers' private dirty memory (smaps_rollup), or use the runner's RSS
  as a proxy, and evict past a cap (e.g. a `--keep-memory=` default of a few GB).
- Consider keeping only states that a cursor move or a `choices` call visits, or every k-th step,
  rather than every `step`.

## Minor (one line each)

- m1. `--prim=event`: a lock's step carries an rf (`3 rf=plain:0`) but `choices` lists `3`. The reply says `"warning":"the default step is not among the options (please report)"`, and choice-check `--options=--prim=event` FAILS on choice/mutex.c and check/condvar.c. `pick` accepts both forms.
- m2. At a deadlock, `choices` returns `count:0` plus a note with `ended:false`; the end needs one more `step`. choice-check flags this as "the run ended (buggy), the session did not" on dl-barrier, dl-pipe-full, fd-poll-lost-wakeup, dl-rwlock-random and spdelay. Suggest `"deadlock":true` or an `end` option.
- m3. If the client is killed during a long `explore`/`random`, the whole tree (P0, W, 64 keepers: 66 processes) runs on until the command ends. The baseline leaves 2 processes; this predates the diff, but keepers amplify it 33x.
- m4. `pick` accepts annotations that do not apply: `3 notify=4` and `2 spurious=0` on a plain load reply `ok:true`. `pick 2` on a read takes a random rf, and the reply does not say which. That is risky for an LLM that hallucinates labels.
- m5. `choices` consumes a command number, so a query changes the seeds of the next `step`/`random`. (Picks with explicit labels are unaffected: with and without interleaved `choices`, the hashes match on msqueue, condvar and session-fd.)
- m6. A kept restore never calls `nest_check_writes`, so file writes across kept states produce no warning (the warning exists for windows).
- m7. The session dir grows by one script per state, without bound: choice-dfs on sc-giveup-assert.c (565k nodes) passed 1.2 GB. My first run of it died of ENOSPC because my own 34 GB scratch output filled /tmp at the time, not because of the diff. The rerun passed.
- m8. `random` replies differ between fork and `--window-replay` after a diverged `continue` (condvar.c, rand seed 2, line 106): fork mode carries `"warning":"diverged at step 4 ... [1.4] lock"` and replay does not. This involves the window/lock divergence and forked randomized execution, not keepers (keep=0 matches keep=64), so it probably predates the diff.
- m9. `step` and `run_until` replies have no `"ms"`, so the keeping cost is invisible to the agent.
- m10. `Choices` returns an empty list on an error reply (e.g. ended) unless strict. An LLM can read that as "no options"; give it `.error` or raise.
- m11. The `branch()` finally clause calls `restore`. If the session died, that raises a second error that hides the first.

## Constraints

- c1. User spin loops (`while (!flag);` on an atomic) make the choice tree infinite: the spinner may always re-read the old value, and nothing parks it, as in randomized execution. A DFS needs a depth bound (`adv/spin.c`).
- c2. Sockets: keeping and the default probe are both refused. The target probes still run but execute no user code: the probe ends at the first choice point. On session-fd-socket's program (pipes, eventfd, socket), 15 random walks with `choices` called twice per node completed with no false deadlocks and stable options.
- c3. A crash in the default probe's step (SIGSEGV) is contained: the probe reports and W goes on (`adv/crash.c`).
- c4. Waiting for a spawned child (`posix_spawn` + `waitpid`) fails under C11Tester even in plain randomized execution (`adv/spawnw.c`), so I could not test keepers against it.

## What was run

### Regress and oracles
- `test/regress/run.sh` (CDSPASS=lib-next/libCDSPass.so, worktree libmodel, 3 shards): **903 passed, 0 failed** (328 + 291 + 284).
- `test/hybrid/fork-replay.sh`: **11 passed, 0 failed**.
- `window-oracle.py --fork-replay`: 204 windows, 0 failed (2085 scripts identical); `--park`: 331 windows, 0 failed (3592 identical); `--fd`: 90 windows, 0 failed (1172 identical).

### 1. Refactoring safety (`rf_verdict`)
- By reading: `rf_verdict` keeps process_read's order (set_cas_read_mo, r_modification_order, then SC only when coherent and not given up). acqcv and scOK have the same values as before.
- Recorded scripts, base against new, same binary with LD_LIBRARY_PATH swapped. 205 programs (193 regress programs, choice/*.c, ms-queue, linuxrwlocks), each `-x 60 --seed 3 --record` and `-g --record`. Step lines are identical for every deterministic program. The differences were:
  - backtrace paths in the summaries;
  - runs cut by timeouts (collect-*, perf-*);
  - programs that differ run-to-run on base itself (seed-determinism, script-checks, script-replay, sc-giveup-replay: base against base also differs).
- Re-running with a fixed `--epoch` confirmed this. weak-cas-budget `-g`: 6717 of 6717 scripts identical.
- Throughput, median of 7 alternating runs:

| program | base | new | change |
|---|---|---|---|
| bm-atomic `-x4` | 4.975 s | 4.942 s | -0.7% |
| ms-queue `-x3000` | 3.925 s | 3.937 s | +0.3% |
| linuxrwlocks `-x3000` | 3.667 s | 3.639 s | -0.8% |

  No regression.

### 2. Choice completeness
choice-check `-n 300`:

| result | programs |
|---|---|
| ok | sc-giveup-assert (5065 steps), seqcst, iriw-sc, weakcas default, `-w 1` and `-w 0`, cas2, rwlock-trylock-spurious, fd-eventfd-wakeup, fd-select-eventfd, timeout-bounded-retry, condvar |
| only the m2 deadlock-end artifact | dl-barrier, dl-pipe-full, fd-poll-lost-wakeup, dl-rwlock-random |
| m1 | mutex.c and condvar.c under `--prim=event` |
| hides M1 | spdelay |

- Weak CAS "never twice in a row" is respected after a picked `cas-fail`.
- M1 found by a DFS of outcomes (`dfs.py`).
- choice-dfs on sc-giveup-assert.c (SC give-ups, with sleep sets): **ok**. It found 40 graphs, equal to -g's 40, over 9712 executions (2740 complete, 6972 abandoned at give-ups) and 565k nodes, in 1129 s (9 executions/s). Its session directory exceeded 1.2 GB (m7).

### 3. Probe side effects
- File writes: M2. Hang: M3. Crash: contained (c3). Sockets: c2.
- Author's choice-check, default set, `-n 1000`: all 10 programs ok.
- `choices` leaves the cursor's state unchanged: the same pick paths with and without `choices`/`choices nodefault` before every pick give identical hashes and thread lists. Checked on 5 paths each of msqueue, condvar and session-fd.

### 4. Keepers
- **Differential test.** `rnd/rand.py` sends random commands (step, choices, pick from choices, restore, randomized execution, run_until end, states, window, explore, continue) under keep=64, keep=2, keep=0 and `--window-replay`, and compares normalized transcripts. Programs: msqueue (4 seeds x 200 to 250 commands), session-fd, session-fork-offsets, session-sc, condvar, spdelay, fwrite (O_APPEND file), and mutex plus session-prim-event under `--prim=event` (2 seeds x 150 each).
  - keep=2 and keep=0 are identical to keep=64 everywhere.
  - `--window-replay` is identical except for execution numbers in `eN.scr` names and m8.
  - The runs mixed kept, in-place and replay moves, e.g. kept 86, in-place 17, replay 11.
- **LRU stress.** `keep/stress.py`: 3000 random restores, picks and steps on msqueue, about 1222 states. keep=4: 0 hash mismatches (kept 44, replay 1735). keep=64: 0 mismatches (kept 350). 6 and 66 processes before quit, 0 after.
- **Abrupt endings** (`keep/drive.py`, 100 steps then 20 restores; counted with `pgrep -x`):

| ending | processes left |
|---|---|
| quit | 0 |
| client SIGKILL while idle | 0 |
| P0 SIGKILL (idle and mid-explore) | 0 within 5 s |
| runner SIGKILL (idle and mid-explore) | 0 within 5 s |
| client SIGKILL during explore/random | 66 stay until the command ends (m3) |

- **Memory.** M4.
- **Restore across windows and explores.** Covered by the random transcripts (window, explore, outcomes and continue interleaved with restores to older states), all equal.
- **fd offsets and pipe copies.** fork-replay.sh (session-fd, session-fork-offsets, session-fd-socket, session-prim-event, ...) all identical. Random transcripts on session-fd, session-fork-offsets and fwrite are identical under kept and `--window-replay`. `adv/fread.c`, which reads back the size of a file it appends to, gives the same outcomes kept and replayed.

### 5. LLM usability
16 threads (`adv/t16.c`, after `step 150`):
- One `choices` returns 132 options, **18.5 KB of JSON** (about 5k tokens) in 8 ms, from 10 probes.
- Every read option repeats the full `write` object (label, thread, at, value).
- `state` is 2.7 KB.

Bad picks:

| pick | reply |
|---|---|
| `99` | "thread 99 is not runnable (runnable: 2 3 4 5 6 8 10 13 15 16)" |
| `2 rf=9.9` | "thread 9's action 9 is no write (so far) (candidates: plain:0 2.2=0 4.6=22 ...)" |
| `garbage` | "script .../s1.scr, line 161: unknown directive: 'garbage'". It names an internal file and line where the pick text itself would serve better. |
| a stale label after restore | "thread 16 is not runnable (runnable: 1)" |
| `3 notify=4`, `2 spurious=0` on a load | silently accepted (m4) |

## LLM-usability critique (short)

- **Labels.** The labels are good: they are script steps that `pick` takes verbatim, and `kind` and `write` explain them. The `threads` array with `next`, `at` and `options` is the best part of the reply.
- **Size.** Output grows as threads x candidates. An agent needs `choices thread=T` and a compact mode: options grouped per thread, writes listed once and referred to by label.
- **Default probe.** It should be off by default for agents, because of M2 and M3. Its value (what randomized execution would do next) does not justify running user code on every query.
- **Ended or deadlocked states.** Make them explicit (`ended`, `deadlock`) instead of `count:0` plus a note.
- **Strict pick.** `pick` should reject steps whose annotations do not match the action (m4), and echo the rf it chose when the step left it open.
- **Cost.** Report each command's cost (`ms`) everywhere, `step` included, so an agent can see the keeping overhead (M4).
