# Gate 29: hybrid step 9 (timed waits: one per-thread timeout decision)

Branch hyb9-timeout in wt-hyb9, `git diff b197945..hyb9-timeout` (commits 1b2e65b, ee11308, 9046744, a33fa1c, 52440fc; next merged at 4ec9779). This is the only review this diff gets.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate29/` (below: `$G`).

## Verdict

**The step-9 code itself is correct. I found no major in it.**
- `-g` is unchanged: regress, the GenMC corpus and a line-by-line equivalence read of every converted call site all agree.
- Randomized execution schedules are unchanged.
- Scripts round-trip.
- Divergences across a switch are reported, not silent.

**One major (M1)**, which this diff did not create but does expose: trace hashes contain libmodel's own addresses. So every libmodel rebuild that changes the data layout does three things:
- it breaks every recorded script's `expect-hash`;
- it breaks every pinned session hash;
- it breaks every stored scene's `exact` verdict in F's store.

It should be fixed before F's store is relied on as a regression oracle. It can be fixed in this branch or right after it.

## Runs

| check | result |
|---|---|
| `test/regress/run.sh`, all 347 files, CDSPASS=lib-next (3 shards) | **1029 passed, 0 failed** (baseline 1007 on b197945, plus 22 new lines) |
| `test/hybrid/fork-replay.sh` | **38 passed, 0 failed** |
| GenMC corpus, `-g -M genmc`, lib-next against hyb9, `--all` (the author's run filtered out 662 of 668), `-j4 --timeout 60` | **611 OK, 0 differences**, 57 NOBUILD (the same set on both). barrier50.c timed out at 60 s on lib-next while the run was loaded; I re-ran it at 400 s and both libraries give the same counts (c=12800 b=18354 p=11110). |
| randomized execution `--record`, `-x30 --seed 7`, 8 programs with no timed operations (test/hybrid msqueue, stacks, twophase, points, symmem, names-pool, hashtable.cc, stacks.cc) | the scripts are **identical** once addresses are normalised. The only differences are the `lock 0x…` comments and `expect-hash` (see M1). |
| record, then `--replay` and `--record` again, randomized execution, `-x15 --seed 11` (sleepy, tl2, sj, st, tl, and tw.c below; 46 of the 90 scripts carry `timeout`) | 90 of 90: `trace hash matches`, and the re-recorded script is **byte-identical** |
| `-g` record and replay (tl2, tw) | every script matches except one, tw `g8.scr`. That script has a resumed TIMEOUT_WAIT and diverges "thread 3 is not runnable". **lib-next fails the same way**, so this predates the diff (m5). |

## Correctness items

### 1. `-g`

- **Counts.** No `-g` change on regress or the corpus. I read every converted site against the old code:
  - timed lock and rwlock, timed join, tryjoin, futex, sem, condvar, poll, select and epoll (`fd_wait`, `wait_ready`), sleep and yield;
  - in each, the loc key, the site, `eff`, `reads`, `start`, the block region (`BLOCK_PRIM` at take) and the `timePasses` deadline are the same as before.

  `TrustController::pickBool(CK_TIMEOUT)` is new, but `-g` never asked it before.

  There are only two side effects:
  - futex: the deadline is now computed before the word loads, so it is about 1–2 µs earlier on the clock (m3);
  - a timed join of a thread with cid ≥ 4096 now sets `BLOCK_PRIM` before `pthread_join` (m4).
- **The two stated changes are correct.** I fixed the seed to make them reproducible (`--seed 3 --epoch 1000000000000:1000000000000`; files in `$G/t/`).
  - **tl2 `--prim=event --window 8`** (lib-next 4/1, hyb9 3/1).
    - The prefix: T2 holds m and sleeps. T3 is in its first timedlock, its trylock (rf=2.2) has failed, and it is in its retry pause.
    - Under full `-g`, T3's failing trylock sequence goes timeout, timeout, then block on the third failure. So with first read L, `-g` has [L,U] and [L,L,U] complete and [L,L,L] blocked, plus [U] with a first read of U.
    - The window (hyb9): the retry reads U → complete; [L,U] and [L,L,U] → complete; [L,L,L] → blocked. That is 3/1, the same rule as `-g`.
    - lib-next allowed one extra timeout, because the randomized execution-begun call's mark was a zeroed `TrustMark()`; that gave 4/1.
    - So the new count is the correct one. The other seeds give an 11-event prefix and 1/1/1 pruned on both libraries.
  - **sj `--window 6`** (3/1 → 6/2, the same for seeds 1–6).
    - In the prefix, main has already entered `pthread_timedjoin_np` in randomized mode and is parked in its retry pause.
    - On lib-next, the window ran the rest of that loop with randomized execution's code (`th->is_complete()` and the clock): there was no done-word load and no `-g` timeout choice. So it lost the ETIMEDOUT branch's executions.
    - hyb9 issues the done-word load and asks `expires` in the window, and gets 6/2, the same as `-g` and `--window 0`.
    - This is the intended fix.
- **Hang or cutoff.**
  - A randomized execution mark has `eff=true`, so the first window timeout of a wait that randomized execution began never blocks.
  - Later calls take ordinary `-g` marks, so the rule still bounds the loop (window-timed-retry.c: −T 2, then block).
  - `noteTimeout` with `reads=-1` counts from the window.
  - I found no way for a loop to escape the rule, nor a new early block.
- **Nesting.** There are three cases:
  - **Nested TimedWaits:** these are save/restore RAII on `Thread::tw`. The real nesting is poll/select with no fds: FD_TIMED, then wait_ready's own TimedWait, then `-g` `timed_sleep_point`. All of these are restored in LIFO order.
  - **Signals and cancellation:** libmodel models no signal delivery and no `pthread_cancel` into model threads, so no handler or cancellation path can run inside a timed wait.
  - **Timed-lock retry pause:** this uses `model_nanosleep`, not the public sleep, so there is no nested mark.

  A stale mark after a non-local exit would be harmless: only TimedWait itself reads `Thread::tw`.

  One leftover from before: a nested `-g` `take()` sets `BLOCK_PRIM` and does not restore the outer block region. trust_sleep_point did the same (m6).

### 2. Randomized execution

- **The clock is monotone.**
  - `vclock_advance_to` only moves forward. A forced `timeout` with a deadline already past is a no-op.
  - `timePasses` only raises `vtLast`.
  - A scripted sleeper wake advances to that sleeper's wake time. A sleeper with an earlier deadline then wakes "late", but the clock never goes back.
  - session-timed.c asserts this across a window and continue, and it passes.
- **A deadline in the past:** `expires` → the clock check is true → ETIMEDOUT at once, as before.
- **Replay:** byte-identical; see Runs.
- **No timed operations:** schedules are identical to lib-next; see Runs.
- **With timed operations:** schedules are also identical, for sleepy and v-lockonly, `--seed 1`. The only difference is that randomized execution's own timeouts are now written as `timeout` tokens. They are redundant but harmless, and replay is identical.

### 3. Switching

- The randomized execution→window→continue tests (session-timed.c, session-timedjoin.c, window-timed-retry.c) pass, both in run.sh and in fork-replay.sh.
- **TIMEOUT_WAIT resuming in a window**
  - Reproducer: `$G/tw/tw.c`. T3 holds m2 and makes 6 timedlock tries on m. T2 holds m and then waits on m2. Sessions: `tw2.session`.
  - A window execution in which T3 blocks with TIMEOUT_WAIT, is resumed, and gives up (w1-7, w1-8) cannot be replayed by `continue`.
  - The failure is a **clear divergence**: `"diverged":true` and the warning "thread 3 made no timeout decision after the step … the action: [3.6] sleep". It is **not** a silent wrong replay. It is a constraint (C1).
- Executions w1-2 to w1-4 of the same window diverge with "2.2 is not a candidate". That comes from `-g`'s stale mutex reads against randomized execution's latest-write rule. lib-next shows the same divergence, so it predates this diff.

### 4. Throughput

Deferred by the coordinator mid-review, so it is recorded only. The runs used `$G/perf.py`: ABAB-interleaved medians, `-x1000 --seed 1`, with the corpus run loading 4 cores.

| benchmark | change |
|---|---|
| v-lockonly | +2.4 to +3.7% (4 runs) |
| sleepy | +1.5 to +3.5% |
| v-sleeponly | −1.7 to +4.8% (noise) |

What I learned about the cause:
- Rebuilding b197945 in scratch reproduces lib-next (−0.3 to +1.2%).
- Padding `.text` with 416 bytes on the base gives +1.1%. So the layout noise floor is about 1%.
- These variants did not recover the loss:
  - moving `Thread::tw` to the end of Thread;
  - trying the lock once before taking the mark;
  - padding `.text` in hyb9.
- Reverting only the randomized execution loop of `mutex_timedlock` to the old code (v7) recovers about 0.6 points (v7 +1.8% against hyb9 +2.4%).
- So at most about 0.6% is the new timed-lock loop. v-lockonly makes 693 trylocks and 243 timeouts per execution; the extra cost is the out-of-line, PLT-called ctor, take, expires and pickBool. The rest is within about 1% of layout noise.

It shows only on the synthetic timed-lock worst case, so it is not a major (C3).

I could not run a real program with timed locks: Mooncake hot_standby needs its container's libgflags. The RocksDB targets have no timed locks, and their sleeps are no-ops in the randomized execution path.

### 5. Trace hashes and F's store: **M1 (major; predates the diff, exposed by it)**

`ModelExecution::hash_action` hashes the raw location and return value. Only main-stack addresses are made relative. So the hash contains libmodel addresses:
- the thread-done word in libmodel's `.bss` (`libmodel+0x513a28`);
- the model-heap addresses of mutex state (`lock 0x7fffd28f82a8` becomes `…8320` after this diff);
- and so on.

Any rebuild of libmodel that shifts its data or heap layout therefore changes every trace hash. Step 9 did this by removing a global and growing `Thread`.

Reproducers:
- **Scripts.** `$G/rec/lib-next/msqueue/r1.scr` was recorded with lib-next. Run it as `LD_LIBRARY_PATH=wt-hyb9 C11TESTER='--replay …/r1.scr' ./msqueue` and you get "trace hash differs: b08845af0a585ee0, script expects d0e14978f9e5a5ca / script failed". The schedule is identical. Every one of the 240 scripts from the 8 programs differs only in `expect-hash`. A `--replay` regression suite would fail as a whole after a tool upgrade.
- **F's store.** Run `$G/store/st.py`. It does this:
  - saves the scene `mid` (msqueue, `pick 1;1;1;2;2;2;3;3`) with lib-next;
  - runs `map_check(update=False)` with lib-next and gets `exact`;
  - runs it with wt-hyb9 and gets **`re-found`**, reason "the exact script: the trace hash is 0x7ffb…, not 0x70ef…";
  - runs it with lib-next again and gets `exact`.

  Why this happens:
  - `build.py`'s fingerprint covers only the program binary and its sources, so the store thinks "the build is unchanged".
  - It then tries the exact script, and the hash check fails.
  - The scene silently drops to the description re-find. Gate 28 showed that path can be wrong without warning.
  - With `update=True` it is then saved over.
  - So every libmodel upgrade turns every scene from `exact` to `re-found` and rewrites the store, with a misleading reason.
  - Bugs saved with scripts are affected the same way, through the script's hash failure.
- session-path.c's pinned hash is the same problem; the author re-pinned it in a33fa1c.

Fix, either of:
- (a) Hash addresses inside libmodel's own mappings (its `.data`/`.bss`, the model and snapshot heaps, thread stacks) as region + offset, or by object identity (a mutex as its first-use ordinal). Pin it with a regress test that records with one libmodel and replays with a rebuilt, padded one; the `gate29_pad` trick in `$G/v/v5` works for this.
- (b) At least put libmodel's build ID into the store fingerprint and the script header. A hash mismatch then reads "the tool changed", not "the program changed", and `map check` does not overwrite scenes.

## Minors (one line each)

- m1: `Recorder` writes `timeout` on every randomized execution timeout, even when the clock decided it. This makes the scripts unparseable by older libmodel builds. Harmless, but say so in doc/scripts.md.
- m2: `TimedWait` is built on every timed lock, rwlock and join call, including the fast path where the first try succeeds. That costs about 4 out-of-line PLT calls; see item 4.
- m3: futex `-g`: `futex_deadline` is now evaluated before the word loads, so a relative timeout's deadline (and the clock after a timeout) is about 1–2 µs earlier than before.
- m4: `timed_join` with cid ≥ TJ_WORDS (4096) or no done word in `-g` now takes a mark (`BLOCK_PRIM`) before `pthread_join`. Before, it went straight to the join.
- m5: a `-g` script whose TIMEOUT_WAIT was resumed (grant) does not replay under `-g --replay` ("thread N is not runnable"). This predates the diff (lib-next fails the same way). Repro: `$G/grr/tw/g8.scr`.
- m6: a nested `-g` `take()` (poll with no fds, then `timed_sleep_point`) overwrites the outer wait's block region and does not restore it. This predates the diff (trust_sleep_point did the same).

## Constraints

- C1: a window execution with a resumed TIMEOUT_WAIT cannot be continued in randomized execution (§3). It diverges with a clear warning. Condvar, futex and sem timeouts are not tokenized yet (steps 10 and 11), so their window timeouts replay by the clock and may diverge, also reported.
- C2: a scripted sleeper wake jumps the clock past other sleepers' deadlines. Programs whose control flow depends on clock values can diverge on continue; doc/scripts.md says so.
- C3: throughput is +2.4 to +3.5% on synthetic timed-lock benchmarks, of which at most about 0.6% is attributable to the new loop (§4). This is deferred by the user.
