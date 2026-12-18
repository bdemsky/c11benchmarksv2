# Gate 23: A2 (points, holds, scenes, steer, stalls)

Diff `de7ff0f..agent-a2` (b0a9c0e), worktree wt-a2. Reviewed by reading scene.cc, the session.cc, schedule.cc, model.cc and funcevents.cc diffs and c11session.py, and by running about 20 hand-written sessions on test/hybrid/points.c, hashtable.cc and four new programs (recursion with several actions per line, rwlock/barrier/condvar, ABBA plus a bystander, an unbounded spinner). Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate23/`.

**Verdict: 4 majors.** Hold enforcement, determinism, fork against replay, the hot path and plain randomized execution are clean. The majors are wrong answers from points and scenes, plus save/replay.

## Majors

### M1. A scene is reported met when a point no longer holds (live atoms)
A thread is bound and held the first time its point holds, and MET only checks that every entry is bound (`scene_check`: `all = scene_bound[i] != 0`). For `mem(...)`, `blocked`, `blocked-on=`, `holds=` (and `!` of any of them), other threads keep running and can make the point false before MET. The reply still says `"reached":true` and lists the point.
```
c11tester-session 1
seed 3
run_until adder: mem(stage)==0 & setter: ended
mem stage          # value 12: the point is false
restore 0
run_until adder: blocked-on=mu & setter: ended
state              # adder "status":"ready", not blocked
```
(on test/hybrid/points.c built with `-cds-func-events=user`). The design (§5) says "until every point holds at once". Fix: at each check, re-evaluate the live atoms of bound entries, and unbind and unhold the ones that are false. Or re-check every entry at MET and keep searching. At minimum, document that live atoms latch.

### M2. `save` writes sessions that fail on replay whenever they use hold or release
`holds_changed` records `kexp("holds", h.n)`, a number, but the reply's `"holds"` is an array. Every saved `hold` and `release` line gets `expect ... holds=N`, which fails on replay (exit status 3).
```
c11tester-session 1
seed 3
hold adder at=enter=bump
run_until end
release all
save /tmp/x.session
```
Replaying `/tmp/x.session` gives `EXPECT FAILED: holds: got [...], want 1` and `holds: got [], want 0`: 2 of 3 failed. The same happens on session-scene-ht's own session with save appended (4 to 5 failures). Fix: emit `holds~...` or a count key such as `nholds`. (Not A2's: an `expect` after an unlogged command such as `state` is saved after the previous logged reply, and fails too. It does the same on next.)

### M3. A pending `hold T at=POINT#K` restarts its count at every command, so it fires late or never
Watch counts are created at each `scene_begin_run`, and `in=`'s "inside at the first look" counts 1 again. Splitting the same execution into commands changes where, or whether, the hold fires:
```
c11tester-session 1
seed 3
hold adder at=enter=bump#3
run_until end            # held at the 3rd bump (counter=2): right
restore 0
hold adder at=enter=bump#3
step 4                   # ×10
holds                    # "held":false: never held; the run ends with counter=5
```
The doc says `#K` counts "from the command's start". For a scene that is fine. For a persistent hold, the agent cannot predict where it will fire. Fix: keep hold watches' counts (and lastSeq/truth) in the HoldEntry (per state), so they carry across commands and come back on restore. Or count from the hold command.

### M4. `at=FILE:LINE` never matches a pthread, std::mutex, rwlock, barrier, join or create call, and the reply blames the thread
These actions have no FILE:LINE (their position is "pthread_rwlock_wrlock", "-", and so on). So `at=` on a `pthread_mutex_lock`, `lock_guard`, `pthread_rwlock_*`, `pthread_barrier_wait` or `pthread_cond_wait` line silently never holds. The failure says `"'wr' finished without reaching at=p3.c:16 in every try"` and `"at_line":0`. doc/session.md:743 says "a `pthread_mutex_unlock` is an action", so `at=` would work.
```
run_until writer: at=hashtable.cc:31 tries=3      # the lock_guard line: reached 0 of 3
```
(also p3.c lines 12, 16 and 19). Fix: give the primitive actions the caller's line (the return address), or say so in the doc and the hint ("no action of the model ran at that line; calls into pthread have none: use blocked-on=, holds= or enter=").

## Minors
- m1. `choices` at a stalled state says `"no thread can run, yet the execution did not end (please report)"`. It should say stalled, with the stall reason.
- m2. The stall reason says "(every other thread has finished)" when every live thread is held (`hold 1;hold 2;hold 3`, or `hold main` at state 0).
- m3. rwlock stall reasons are vague: a writer waiting for a read lock held by a held reader says "wr spins (waits for a write)". There is no rwlock name and no holder. A barrier says "spins on bar" and does not say that the missing arriver is held.
- m4. Grammar: `writer:in=resize&reader:enter=get` (no spaces) and `reader : enter=get` (space before the colon) are rejected. A quoted name `in="ht::Map::resize"` is accepted and never matches. Template names with `, ` (`std::map<int, int>::find`) and `operator&`/`operator|` cannot be written: there is no quoting.
- m5. A scene that asks for more threads of a query than exist (4 × `writer:` with 3 writers) runs all its tries. It should be refused at parse, or the hint should say so.
- m6. The events-missing error suggests "-cds-func-events=user (or -cds-func-events-late)". `-late` alone gives no events: it needs `=user` too.
- m7. `hold T at=POINT` replies `"held":false` even when POINT already holds at the cursor. `pick` can then run T past it.
- m8. Randomized execution from a state that is stalled at the cursor runs all N executions, each stalling at once (each a full prefix replay with `--keep-states=0`). Answer at once, as `run_until` does.
- m9. `continue K` makes ended states with the window parent's holds, which are meaningless there and listed as `"held":true`.
- m10. A kernel-waiter wake (`wake_kernel_waiters`, reached through `stalled_now(mayWake)` or the filtered scheduler) while a held thread is runnable happens only because of the filter. A replay without holds would not wake it, and its script would diverge. I reasoned this from the code; there is no reproducer (it needs a non-model fd ready mid-run).
- m11. A deadlock among unheld threads that is detected only when nothing can run (lost wakeup, condvar or futex) is reported as "stalled" while some held thread is runnable. Mutex cycles are still caught at once (p4: the same Deadlock groups with a bystander held).
- m12. The scene failure `hint` picks the worst-reached part ("writer#2 never reached in=nosuch ... try steer") even when 100/100 tries stalled because another part was held inside a critical section. The stall should come first when it ended every try.
- m13. c11session.py: `Session()` fails with `AF_UNIX path too long` when TMPDIR is long. This predates A2.
- m14. `sched_filter` is reached through the GOT (two loads per `select_next_thread`). Hidden visibility would make it one. The cost is not measurable.

## Constraints
- c1. Windows ignore holds, as documented and warned. `-O2 -late` turns tail recursion into a loop, so `in=rec#3` never holds. The reply's `ran_in` shows rec, but not that it was entered only once.
- c2. Live points (`mem`) are only sampled at scheduling choices, so a value that exists between two choices of other threads is missed.

## What checked out
- **Determinism:** the same session and seed gave byte-identical replies twice. The same held/scene/steer session under the default, `--keep-states=0` and `--window-replay` gave identical replies, apart from `via`, `kept` and `ms`. This covered hold, scene, randomized execution from held states, a window from a scene, `continue`, restore chains and release.
- **Holds enforced:** no held thread ran in any run. The eager-store path (`chosen_thread`) is filtered in model.cc, sleepers are filtered, and `pick` of a held thread is refused. All threads held gives an immediate stall (step, run_until, randomized execution). Holds come back on restore, kept and replayed.
- **Point semantics:**
  - `in=rec#2` and `#4` with recursion, `enter=rec#3` and `return=rec#2` were right (the counter values matched).
  - Two loads and a store on one line: `at=L#2` picks the second action.
  - `read(L)==100`, `store(L)>=105`, `cas=fail#1` and `cas=ok` were right.
  - `!at=` on a thread created later holds at its start.
  - An inlined `enter=tiny` matches with `=user` at `-O1` and `-O2` (with a warning), and not with `-late` (documented).
  - JSON points with `n` work, and bad keys give clear errors.
- **Stall explanations:** the mutex case names the holder and that it is held ("waits for mutex m, held by held thread ..."), as does join. Spin and barrier are acceptable (m3).
- **Steer:** deterministic. An unbounded spinner with the scene unmet stops at `max` (5 × 200000 steps in 1.3 s), so there is no hang; the default 100 × 100000 is about 13 s. Starvation is impossible: unwanted threads get 1 choice in 8.
- **Rates** (scene-rates.py --check, defaults): plain 0/500, from the scene 115/500 (23%), random 61/200 against steer 184/200. This reproduces the author's figures.
- **LLM-facing size:** a 4-part scene failing 100 tries replied in 2.8 KB, with per-part reached, atoms, at_line, values and ran_in, plus summary and hint. That is concise and useful.

## Runs
| run | result |
|---|---|
| a2, new plugin (lib-next) | 938 passed, 0 failed |
| a2, old plugin (fix7-pass) | 914 passed, 0 failed, 11 skipped |
| next de7ff0f, old plugin | 913 passed, 0 failed, 9 skipped (A2 adds session-points-noev, +1, and 2 skips) |
| next de7ff0f, new plugin | 933 passed, 1 failed: timedwait-loop.cc, a clang crash under 4 parallel suites; passes on a rerun, and passed in the a2 run |
| test/hybrid/fork-replay.sh (new plugin) | 21 passed, 0 failed |

fork-replay.sh only runs `session-*.c`, so session-scene-ht.cc was compared by hand in the three modes: identical.

Throughput, the median of 7 alternating runs, the same binary with LD_LIBRARY_PATH swapped, `--seed 3`:

| program | next | a2 | change |
|---|---|---|---|
| bm_atomic (4×2000 acq_rel RMW + load + plain) `-x200` | 4.065 s | 4.124 s | +1.4% (noise range 3.98–4.25) |
| ms-queue `-x3000` | 5.330 s | 5.327 s | -0.1% |
| linuxrwlocks `-x3000` | 3.027 s | 3.026 s | 0.0% |

The hot path is one load and test of `sched_filter` per scheduling decision. The function-event hooks are unchanged when idle, and the `fe_note` log runs only with stacks kept (a session). Plain randomized execution and `-g` do not reach scene code.

## LLM usability
- **Good:**
  - Failure replies are compact and actionable: per-atom `held_in_tries`, `at_line`, `values` and `ran_in`, plus a one-line summary and a hint.
  - Stall reasons read as sentences and name holders.
  - Warnings for unknown symbols and later threads.
  - The JSON form, and Python builders that read naturally (`writer.inside('resize') & reader.enters('get')`).
- **Weak:**
  1. The grammar is whitespace-sensitive around `:` and `&` and has no quoting (m4), which is the commonest way an LLM will trip.
  2. `at=` on lock lines fails silently, with a misleading "finished without reaching" (M4).
  3. `#K` semantics differ between scenes and persistent holds (M3).
  4. "reached":true can be false for live points (M1). An agent will trust it and randomized execution from a wrong scene.
  5. Every reply at a held state repeats the full stall object (about 700 B with `waiting` and `held`). A `"stalled":true` plus the reason sentence would do, with details on `holds`.
