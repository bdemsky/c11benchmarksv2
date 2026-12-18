# Gate 30: hybrid step 10 (condition variables under `--prim=event`)

Branch hyb10-condvar in wt-hyb10, `git diff 8cd89a8..hyb10-condvar` (commits 4a6dac9, 3cf59b8, c4c3106, 17cc8ba; next merged at df78e4e/79fc920). This is the only review this diff gets.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate30/` (below: `$G`). Programs are in `$G/p` (litmus), `$G/w` (windows), `$G/fz` (the regress condvar programs, built), `$G/s` (scripts) and `$G/model/mine.py` (my programs in the Python model). `$G/bld` was a private copy of wt-hyb10 whose duplicate-graph check also covered buggy (deadlock) graphs (the patch: `noteGraph(graphHash() ^ const)` for TEXEC_BUGGY in `endExecution`). I deleted it after the run.

## Verdict

**The exploration is correct.** On every program I tried, the `-g --prim=event` outcome sets equal the Python model's brute-force sets, and its counts equal the model's graph counts. I found no duplicate graph, complete or deadlock. I found no spurious happens-before edge in either mode. Randomized execution outside sessions is unchanged.

**Two majors**, both outside the core exploration:
- **M1.** `-g --prim=event` reports a false "Deadlock detected" when main returns while a waiter is parked.
- **M2.** A lost notify that reads a chain state other than the end is in `-g`/window graphs, but randomized execution cannot follow it. So `continue` diverges into a window's lost-wakeup deadlock, and `-g` scripts fail to replay in randomized execution.

## Runs

| check | result |
|---|---|
| `test/regress/run.sh`, all 354 files, CDSPASS=lib-next (3 shards) | **1091 passed, 0 failed** (the author reported 1090/1091; the session-path repin fixed the last one) |
| `test/hybrid/fork-replay.sh` | **40 passed, 0 failed** |
| `test/trust/window-scripts.sh` | **5 passed, 0 failed** |
| binding counts I re-ran (gp, pd, w3s2, t2, a, b, e2f) | all equal condvar-rereview.md |
| word randomized execution, hyb10 against lib-next, `-x300 -s77`, fixed epoch, 12 condvar programs | per-execution action counts and outcomes **identical** (the hashes differ only by addresses: the cv struct grew) |
| defaults | outside sessions `primevent=false` (word); sessions open windows with `"prim":"event"` |

## Majors

### M1. False "Deadlock detected" in `-g --prim=event` when main returns with a parked waiter

`finishRunExecution` classifies such an execution as `TEXEC_BLOCKED` (`cv_waiter_parked() && main_returned()`, model.cc:770). But `finish_execution` then runs its end check:

```
is_complete_execution() && is_deadlocked() && !has_assume_blocked()
```

All three hold:
- `main_exited()` is false in -g;
- main's THREAD_FINISH counts as a blocked thread;
- the waiter's pending action is the wait, not an ASSUME.

So it prints `[BUG] Deadlock detected` and counts the execution in "Number of buggy executions", while TruSt counts it as blocked. Word mode and randomized execution report nothing for the same program.

Reproducer, in-tree: `test/regress/nodl-idle-worker-at-exit.c`, whose comment says "not deadlocks". Its EXPECT only greps `TruSt: buggy executions: 0`, so it passes anyway:

```
$ C11TESTER='-g --prim=event' ./nodl-idle-worker-at-exit
  [BUG] Deadlock detected
Number of buggy executions: 1 ... TruSt: blocked executions: 1  TruSt: buggy executions: 0
$ C11TESTER='-g --prim=word' ...   -> Number of buggy executions: 0
```

Also `$G/p/mr.c`: one waiter, main returns. lib-next `-g --prim=event` reports nothing.

**This is the author's open point 1.** `cv3.c` "hits a deadlock first" because of this false report.
- Without -G, the assertion is still reported: the false deadlock does not stop the exploration, since TruSt counts it as blocked.
- Under -G, cv3 prints 6 deadlocks plus 2 Aborts, with "Number of buggy executions: 8" against "TruSt: buggy executions: 2".

The rereview's cv3 binding row ("deadlock, neither woke 4" and so on) describes these same 6 graphs. The model calls them deadlocks; C11Tester's convention (word, randomized execution, the nodl test) is that they are not.

**Fix:** skip the end-of-execution deadlock check when the TruSt status is BLOCKED, or make `has_assume_blocked`/`is_deadlocked` treat a parked condvar waiter after main returned like the word encoding's probe. Then make nodl-idle-worker-at-exit also `EXPECT-NOT: -g --prim=event => Deadlock`.

### M2. A lost notify reading a stale chain state cannot be followed by randomized execution: `continue` diverges, and `-g` scripts fail

In `-g`, a notify that finds no waiter is a pure read of the cv chain. It may read any consistent state, not only the chain end. That is correct and needed: it is how the lost-wakeup deadlock of the rereview's P3 example is found.

But randomized execution applies every condvar operation at the chain end, and the script follower checks the notify's rf strictly. So any graph where a lost notify reads a non-end state does not replay in randomized execution.

**(a) Window `continue`.** `$G/w/p3.c` is the P3 example:
- T1 does a timed wait with a 4.5 µs deadline;
- T2 does an untimed wait;
- T3 does lock; unlock; signal.

Session (`$G/w/ses.sh ./p3 ...`):

```
pick 1;1;1;1;2;2;2;4;4;4;2;2;2;2;3;3;3   # T1 waits, T3 lock/unlock, T1 times out and finishes, T2 waits
window ; explore      -> complete 1, buggy 1, exhaustive   (correct: the deadlock is found)
continue 3            -> "diverged": true
  diverged at step 20: 2.4 is not a candidate (candidates: 3.3); the action: [4.4] notify_one
```

The window's deadlock execution has T3's notify read T1's leave (2.4) and not T2's join (3.3), which is in the prefix. Randomized execution can only read 3.3, so it wakes T2.

So the window finds the lost wakeup, but the user cannot `continue` into it. Note that `outcomes` does not mark the group as non-continuable.

**(b) `-g` → randomized execution script replay.** These are complete and buggy scripts from `-g -G --prim=event --record`, replayed with `--replay` in randomized execution (`$G/s/rr.sh`):

| program | failed / replayed | notes |
|---|---|---|
| t2u | 6/33 | all of them lost-wakeup deadlocks |
| lit `e` | 1/4 | the deadlock |
| pc22u | 24/196 | complete runs, e.g. `notify 5.4 reads 4.4` (the state where consumer 2 is signalled), while randomized execution's end is 2's consume 2.4. Both states have no waiter, so the effect is identical. |
| hb1 | 2/2 | |

`-g` → `-g` replay: 0 failures. Randomized execution → randomized execution replay: 0 failures. Word `-g` scripts never replay in randomized execution (226/226 fail on t2u), so this is not a regression. But it breaks the claim in cv_resolve's comment ("a script of -g's replays in randomized execution") and the step-10 acceptance item that `continue` does not diverge.

**Fix (suggested):** when randomized execution follows a script, accept a notify whose recorded rf is a chain write in whose state no thread waits, and perform it as a lost notify, waking nobody. This is semantically right: the notify is not hb-after the joins it does not see, so it can precede them in the total order of cv operations. Recording such a notify as `notify=lost`, not by rf, would also make the pc22u-type cases match.

## Constraints and resolved questions

- **Open point 2, the condsync randomized execution race, is resolved: there is no randomized execution sync bug.** Randomized execution does report the race in prim-event-cv-condsync.c in every config. With `-x300`, hyb word, hyb event, hyb event `--cond-sync`, lib-next word and lib-next event each report one race: race reports are once per location per run.
  - Per execution (`-x1`, 300 seeds, `$G/p/hb1.c`), without `--cond-sync`, **every** complete execution races, in hyb event, hyb word and lib-next.
  - With `--cond-sync`, the notified executions do not race. 115 of the 156 executions that drew a spurious wake-up do race, which is real: randomized execution's spurious wake-up returns without a notify.
  - Possibly the author counted runs and not executions.
- **No spurious hb edges.** These were tested in -g (event, word, `--cond-sync`) and in randomized execution (`$G/p/hb1-5.c`):
  - hb1: notify→wake is the only path: race in `-g` event, none with `--cond-sync`;
  - hb3, hb4: release and SC fences around the notify and wake, so the chain's relaxed RMWs do not take part in fence synchronization: race in `-g` event, none in word;
  - hb2, hb5: the mutex (including the runtime-made release) carries the edge: no race in any mode.
- **The randomized execution flow** (`$G/fz/fz.log`) covers 45 programs: the 29 regress condvar programs, the lit set, and mine, each run `-x1000 -s1234` in hyb word, hyb event and lib-next.
  - Bug rates are equal to the run, ±1 (606 against 607 on lit `a`).
  - Correct programs give 0 bugs in all configs: no false deadlocks and no false positives.
- **Duplicates:** none. `$G/bld` adds `noteGraph` for TEXEC_BUGGY under a separate hash. It was run over 40 programs, including n3ab (5604+1998), n3abu, gp, pd, w3s2, pc22, cxx1 and cxx2: 0 duplicate deadlock graphs and 0 duplicate complete graphs. free-collect and nodl-yield-progress exceed 300 s in `-g` in both encodings.
- **Retry loops:**
  - A timed retry loop with nothing changing blocks after `-T` (tl2, tl4, and the regress loops all terminate).
  - A loop that **counts** its timeouts (`n1++`, tl3/tl.c) is effective every iteration, so the rule never fires. `-g` is cut off by `-b`, and tl.c with two waiters did not finish in 900 s at `-b 500`.
  - Word is no better: it stops the whole exploration after the first cut-off execution, with 0 complete.
  - This is a constraint, not a regression.
- **P6 (the author's point 4)** and **the unrecorded resolve rf (point 3):** constraints.
  - No `-g`→`-g` replay failed, because the `timeout` token decides leave against consume.
  - Consume order is not observable.
- **Randomized execution → `-g` replay fails for every condvar program** (and for mutex-only m3) in both encodings and on lib-next. This predates the diff.

## Missed behaviours: outcome sets

Each program prints which waiters woke (flushed in the thread, so deadlocked executions show it), plus `END` on completion. Sets are compared over complete and deadlock executions. Model = `brute()` of condvar-model/sim.py on the same program.

| program | event | word | model | counts event = model graphs |
|---|---|---|---|---|
| n3ab: 3 waiters, locked broadcast and signal | 8 outcomes | same | same | 5604 + 1998 = 5604 + 1998 |
| n3abu: the same, notifies unlocked | 8 | same | same | 4080 + 1728 = 4080 + 1728 |
| t2u: timed waiter, waiter, unlocked signal | 3 (complete `to`; deadlock `ok`; deadlock `to`) | same | same | 22 + 11 = 22 + 11 |
| pc22u: 2+2 while-predicate, signal after unlock | complete only | same | same | 196 = 196 |
| pc22b: 2+2, broadcast under the lock | complete only | same | same | 136 = 136 |
| cxx1: std::condition_variable, wait(pred), wait_for(pred), notify_one/all | 2 | same | n/a | |
| cxx2: condition_variable_any + shared_mutex | 3 | same | n/a | |
| dr, dr2: destroy/init between rounds | same | same | n/a | |

Windows: `$G/w/ses.sh` on `$G/w/p3.c`.
- **A timed waiter whose deadline randomized execution passed but which has not resumed (P3a):** the window gives exactly the full program's three outcomes (complete `to`; deadlock `r1=0`; deadlock `r1=110`), claimed exhaustive.
- **P3b's cut:** the window finds the lost-signal deadlock.
- **`continue` of blocked executions, then `random 100`, then a new window and explore:** no divergence, and the claims are consistent.
- **A waiter randomized execution chose a spurious wake-up for, still asleep at the cut:** the spurious wake-up is forgotten, and the window gives the two deadlocks of lit `a`.

## Minors (one line each)

- P7 is not implemented. `pthread_cond_destroy` neither ends the `-g` chain nor reports waiters, and after `init` at the same address `-g` reads the old chain while randomized execution restarts it: `-g`→randomized execution replay of `$G/p/dr` fails on 8 of 9 scripts.
- Window `outcomes` `ends` shows a thread parked in a cv wait as `ready` (e.g. `T3:ready` in a lost-wakeup deadlock); it should say blocked on the condvar.
- The test nodl-idle-worker-at-exit.c should assert `EXPECT-NOT ... Deadlock` (it would have caught M1).
- prim-event-cv-condsync.c could add a randomized execution line (`-x50 --prim=event => Data race`) to pin open point 2's answer.
- `ATOMIC_NOTIFY_ONE` now calls `set_thread_operand` in word randomized execution too: harmless, but unconditional.
- In randomized execution event mode a timed-out or spurious waiter stays on the waiter list until it resumes, so a notify may pick it (wait returns 0). This is valid, but it shifts randomized execution's distribution from word's. Document it.
- Performance: nothing quadratic or 10x seen. Event `-g` is faster than word on every program above.
