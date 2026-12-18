# Gate 37: hybrid step 13 — futex queues without a mutex, semaphores as counting mutexes, `--prim=word` removed

Branch hyb13-noword in wt-hyb13, `git diff f068301..hyb13-noword` (8904750 TI-31, 73dc635 chainCandidates O(threads), 79a3a19 merge, 1ecea51 word removal). This is the only review this diff gets.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate37/` (below: `$G`).
- The litmus programs are in `$G/lit/` (they use the author's `fx.h` plus `LD`/`ST`/`FSC` macros).
- `$G/build.sh OUTDIR src...` links against wt-hyb13 with the lib-next plugin.
- `$G/r.sh new|next EXE OPTS` runs one program.
- Outcome sets: `$G/oc1/{new,word,oev}.json`, made with the author's `oc.py` (word and oev are lib-next with `--prim=word` and `--prim=event`).

## Verdict

**The `-g` semantics of TI-31 hold up.** I found no lost wakeup, no missed outcome and no duplicate graph:
- FUTEX_WAKE as an always-RMW that synchronizes gives the wake-to-join hb the kernel's bucket lock gives.
- The SC fences model the two `smp_mb`s correctly in the store-buffering shapes.
- Semaphore store buffering stays forbidden, and timed waits get every outcome.
- Windows over futex and semaphore state agree with the `-g` oracle.

There are **three majors**:
- **M1:** every randomized execution script of a program that calls FUTEX_WAIT diverges on replay. This includes the bug scripts the tool prints ("it repeats the execution"). It is a regression from lib-next, where the same scripts replay 100%.
- **M2:** a futex wake that wakes more than 8 threads records a script that the parser rejects.
- **M3:** with more than 29 waiters on one futex, `-g` (and so a window) wakes only 29 of them. The others stay parked, giving a false deadlock.

All three are in the new code. Each has a local fix.

## Runs

| check | result |
|---|---|
| `test/regress/run.sh`, all files, CDSPASS=lib-next, 3 shards | **1373 passed, 0 failed** (437+475+461) |
| `test/hybrid/fork-replay.sh` | **43 passed, 0 failed** |
| `test/trust/window-scripts.sh` | **9 passed, 0 failed** |
| GenMC corpus, `prim-compare.py --base lib-next` (mutex programs, `-g -M genmc`, 60 s timeout, -j 5) | see the "GenMC corpus" section |
| Outcome sets, 19 new litmus programs × (new, lib-next word, lib-next event), `oc.py` | new = old event on all 19 (sets and deadlock verdicts). Against word, only the expected differences: wake counts (`n=`) now returned (f1, f3, f4), and s7 (a race hidden in one order, see m3) |
| `-g -G` duplicate check, 57 programs (the author's 38 + my 19) | **0 DUPLICATE**. Timeouts at 120 s: d4, m3, m7, q2, q7, q8, s1-sem-aba. q2-bitset times out in all three libs (an unbounded EAGAIN spin), so it is not this diff |
| Randomized execution `-x 300`, 57 programs | no false deadlock or bug. The deadlocks found (a6, a7, f2, l5, q8, s1-sem-aba, s6) are all real |
| `window-oracle.py --fork-replay` on 9 futex/sem programs (a1 a3 a5 s1 s3 s4 s5 f3 f4) | **189 windows, 0 failed**. 21 were refused as uncertified and 21 had an S-cut loss, all explained (each "rejected at futex wait": the SC fence). Fork vs replay: 210 windows, 876 scripts identical |
| `window-oracle.py --threads` on 6 futex/sem programs | 157 windows, **9 "failed"**. All 9 are an oracle gap, not a runtime bug (m1) |
| finish=run sweep: 8 programs × 3 cuts × 3 window threads | no buggy, blocked or too-long finish |

## Major

### M1. Randomized execution scripts of any program with FUTEX_WAIT diverge on replay (regression)

`futex_wait_q` glues the join, the word's load and (by the forced continuation) the confirm or leave into one step in randomized execution. This is `Thread::prim_glue`.
- In `ModelChecker::handleChosenThread`, `rmwr = curr->is_rmwr() || prim_glue > 0` makes the continuation forced (`chosen_forced`), so the recorder writes no step for the load or for the confirm/leave. They fold into the join's step (`2 @2.3`), and the next recorded step of that thread is `@2.6`.
- On replay, the controller is a `ScriptController`, so the code sets `glue = controller->kind != Controller::SCRIPT`, i.e. false. The thread's next action is then the load 2.4, and the step diverges: "the step's action is 2.4, not 2.6".
- doc/scripts.md promises the opposite: "a futex wait's join, its load of the word and its confirm or leave are steps of their own".

Reproducer (`$G/lit/b1-bugscript.c`: one waiter, `FUTEX_WAKE(1)`, an assertion after the join):

    L=/home/bdemsky/mc/benchmarks/wt-hyb13
    C11TESTER="-x 20 --record=f%d.scr" b1.exe       # 20 buggy executions
    for s in f*.scr; do C11TESTER="--replay $s" b1.exe; done
    #   wt-hyb13: 0/20 replay ("diverged at step 6 ... the step's action is 2.4, not 2.6")
    #   lib-next: 20/20 replay (trace hash matches)

The same holds for the scripts the CLI writes by itself. `--window 1000 -x 3` on b1 prints "execution 1's script (it repeats the execution): c11tester-window-1.scr", and that script diverges at step 6.

Rates with `-x 30 --record`, then replay:

| program | replays |
|---|---|
| a5 (one waiter) | 0/30 |
| f1 | 0/30 |
| a1 | 16/30 |
| l3 | 10/30 |
| n1 with 3, 8 or 3+58 waiters | 0/5 |
| s5 (semaphores only, no futex) | 30/30 |

Not affected:
- Session scripts. A session's randomized execution-group script replays with `diverged: false`, and a scene saved and map-checked on the same build is `exact`.
- `--window-replay`, which agreed with fork on 27 windows of a5, l3 and f1.
- `-g` scripts, which record every event. The window oracle replays them in randomized execution.

Fix: record the glued continuation's actions as steps (a pick that is forced by the glue, not by an RMW), so that a script names the load and the confirm/leave as the doc says. Keep the glue off in replays, since a `-g` script may interleave there. Add a regress line that records a randomized run of a futex program and replays it; none exists, which is why 1373/0 did not see this.

### M2. A futex wake of more than 8 threads writes an unreplayable script

In randomized execution, `process_queue` Q_WAKE calls `recorder->noteNotify(t)` once per woken thread, so the recorder writes one `notify=` per waiter. The `-g` path does the same. The parser, though, caps a step at `SCRIPT_MAX_NOTIFY` = 8 (`script.cc`: "too many notify= choices in one step").

Reproducer (`$G/lit/n1-many.c` with `-DNW=10`: 10 waiters, then `FUTEX_WAKE(INT_MAX)`):

    C11TESTER="-x 3 --record=f%d.scr" n1-10-0.exe
    # f1.scr: 1 rf=2.7 notify=7 notify=5 notify=4 notify=6 notify=9 notify=10 notify=11 notify=2 notify=8 notify=3 @1.8021
    C11TESTER="--replay f1.scr" n1-10-0.exe
    # C11Tester: script f1.scr, line 8090: too many notify= choices in one step: 'notify=8'

The failure is not silent, but every script of such an execution is dead. That covers std::latch, barrier and `atomic::notify_all` over 9 or more parked threads, and their window and bug scripts.

Fix:
- Write no `notify=` when the wake wakes every eligible waiter, because there is no choice.
- Make the list unbounded, or at least as large as CV_PICK_MAXENT.

The runtime id < 64 limit (`qwoken`) is handled cleanly: a window whose prefix woke tid ≥ 64 is refused with "a futex wake of the prefix woke a thread with a runtime id over 63". That is a constraint, not a silent wrong replay.

### M3. More than 29 waiters on one futex: `-g` and windows wake only 29, giving a false deadlock

`q_eligible`, `cvApply`'s subset branch, the pick loop and `adoptCv` all stop at `CV_PICK_MAXENT` = 29 positions. Entries past position 29 are never eligible, and nothing warns.

Reproducer (`$G/lit/n1-many.c` with `-DNW=31`: 31 waiters park, then main wakes INT_MAX):

    C11TESTER="--window-at=n1-many.c:16 -x 1 --window-budget=20" n1-31-0.exe
    # OUT n=29
    # [BUG] Deadlock detected
    # window: ... 1 window execution (complete 0, blocked 0, pruned 0, buggy 1)

With NW=28 the same window has 4 complete executions and no bug.

Plain `-g` hits the same limit with 30 or more threads queued on one word. In practice only windows reach it, for example thread pools.

`adoptCv` has the same cut-off: a prefix wake of an entry at position ≥ 29 is adopted as if it had not woken that entry, so the window's state silently differs from randomized execution's.

Fix: refuse the window (as for tid ≥ 64), and in `-g` report "too many futex waiters" instead of dropping entries. Better, use a wider bitset or a list.

## Minor

- **m1:** `window-oracle.py --threads` fails 9 windows on futex programs (a1, a5, f3). It expects a `-g` execution whose waiter was woken by a frozen thread's wake. The wake-up step ("leaves its wait") carries no `rf=`, so the oracle does not see that dependence; the window is right not to produce it. The oracle suites (window, window-park, window-threads) have no futex or semaphore program at all. Add a5 and s3 once the oracle reads the wake-up's notifier.
- **m2:** An old script recorded with lib-next's default (word) has no `--prim` line and simply diverges (s1-sem-sb: "thread 1 is not runnable"). It gives no hint that it was recorded with the removed encoding, although the `libmodel build` line could say so. lib-next `--prim=event` scripts of semaphore programs also diverge, because the encoding changed.
- **m3:** `sem_getvalue` (and a failed `sem_trywait`) is a chain RMW with acquire/release. Two `getvalue`s therefore synchronize, unlike glibc's relaxed load and unlike POSIX, whose memory-synchronizing list does not include `sem_getvalue`. The race in s7 (`d=1; getvalue || getvalue; read d`) is found in only one of the two orders (`-g`: 1 buggy, 1 complete). It is not missed, but the outcomes are stronger than real.
- **m4:** `--prim=word` in a script's `options` line exits with "--prim=word was removed ..." and does not name the script. `--prim=event` is a no-op, as claimed.
- **m5:** The F store keeps `"prim": "event"` in a window's scope but compares groups only. A window saved with lib-next on a semaphore/futex program comes back `changed` ("blocked@mutex" → "blocked@sem_wait"; old pruned and stalled groups gone). The complete groups and bugs are the same. The scene was `re-found` by its commands ("the tool changed (libmodel build ...)"). This is expected for an encoding change, but blocked, pruned and stalled groups alone could be reported as "tool changed" rather than "changed".
- **m6:** FUTEX_REQUEUE and CMP_REQUEUE still wake every waiter. In `$G/lit/f5-requeue-n.c`, `REQUEUE(1 wake, 0 requeue)` returns 2 in 12 of 94 executions, which the kernel cannot do (it returns at most 1). A stranded-waiter deadlock is missed. This predates the diff (word woke all as well); a TI entry is enough.
- **m7:** The usage text for `-x` ("Maximum number of executions") does not say that `-g` ignores it. That is by design (doc/genmc-mode.md: "stop when the stack is empty instead of at `-x`"), so it is not a bug. With `--record` under `-g`, though, the only bounds are `timeout` and `--window-budget`. The text should say so.

## Constraints (checked, holding)

- **Lost wakeups** (`$G/lit/a*.c`, all three libs agree):
  - a waker that stores relaxed and then wakes unconditionally (a1, a5);
  - a waiter flag in store-buffering form, where the waker has no fence: the deadlock is found, as it is real under the kernel's barriers (a2);
  - the same with a user SC fence on the waker: no deadlock (a3), also when the kernel's load is the only check (a4);
  - relaxed counter RMWs with no fence: the deadlock is found (a7);
  - message passing through the wake: woken waiters always see `d=1` (a5).

  The kernel's `smp_mb` is modelled by the SC fence before the join. Its partner, the user's fence, is in the SC checker. Chain events are not, and they do not need to be: the wake's chain RMW gives the wake-to-join hb.
- **Probes:**
  - A join probe (another waiter tentative) left at the end of an execution counts as blocked, not as a deadlock (j1).
  - A waiter parked when main returns counts as blocked, as in word and old event (p1, p2).
  - Randomized execution's Q_WAKE skips tentative entries. That is equivalent to ordering the wake before the join, since the waiter's later load reads latest.
- **Bitset, WAKE_OP and timed waits:**
  - WAKE_BITSET(2, mask 3) over masks 1, 2 and 4 gives n = 0, 1 and 2, never C (f1).
  - WAKE_OP sets the word before the wakes, and woken waiters see `d=1` (f3).
  - A timed futex wait gives both timeout and woken (f4).
- **Semaphores:**
  - Store buffering through two semaphores is forbidden with trywait (s1) and with getvalue (s2).
  - A timed wait racing a post gives both outcomes and a consistent end count (s4, s5, s8).
  - Two waiters and one post: the deadlock is found (s6).
- **Windows:**
  - Windows over futex and semaphore state adopted from randomized execution (`adoptChain` counts, queues with parked threads) match `-g` in the default oracle (189 windows) and in session-futex-sem-parked.
  - A prefix wake of tid ≥ 64 is refused cleanly.
- **Performance:** no quadratic or 10x problem seen. m8-latch `-g`: 9.1 s new, 9.7 s old event, 7.3 s word (same 2200 complete). `cvSetSubsetPick` enumerates C(m,k) subsets, but those are real alternatives (the futex man page guarantees no wake order).

## GenMC corpus

I ran `test/trust/prim-compare.py --base /home/bdemsky/mc/benchmarks/lib-next -j 5 --timeout 60` over `/home/bdemsky/mc/ref/genmc/tests`. That compares lib-next's word encoding with the new events on the mutex programs. The log is `$G/pc.log`.
- **68 OK**, identical counts. In 8 of them both encodings timed out.
- 728 were skipped (no mutex), and 4 did not build (cooking/MCR2*, lkmm).
- **1 DIFF:** lapor/casw-locks with N=4. Word times out at 60 s; event finishes with 2520 complete, 0 buggy and 0 DUPLICATE.

This sample has no count or verdict difference. It is consistent with the author's 617 runs.
