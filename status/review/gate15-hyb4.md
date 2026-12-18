# Gate 15: hyb4-protocol (hybrid step 4, interactive sessions)

Reviewed: `git diff 8afab94..hyb4-protocol` (efc2200, 8ae2a39, ab85ca6, 1a59c3b) in
/home/bdemsky/mc/benchmarks/wt-hyb4.  I used the worktree's libmodel.so (`make -q`: up to
date with HEAD 1a59c3b) and CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so.
The baseline was lib-next/libmodel.so.  Scratch files are in
/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate15/
(u/ and u2/ hold the usability programs, sessions and mutants).

**Verdict:** 4 majors, all in the protocol or in what saved sessions pin down.  None of
them is a wrong verdict from a window or from randomized execution.

* After `explore`, the cursor is not where the replies say it is.
* `continue K` to a pruned execution lands somewhere else, and a saved session cannot
  detect that.
* `pick` silently truncates long step lists.
* Saved sessions cannot pin which bug was found.

The core machinery held up under every test: replay of states and window executions,
determinism, disconnects, crashes, memory over long sessions, and no change to plain
randomized execution or -g.  An LLM can use this to find bugs.

## What was checked

* **Regression suite.** `test/regress/run.sh` in full: **727 passed, 0 failed**, which
  matches the author's count.
* **Plain randomized execution and -g are unchanged.**
  * By code: the getNextThread condition changed from `!window_on()` to `!genmc_events`.
    `genmc_events` is set only by a window, a session or a -g script, so plain randomized execution and
    -g take the same path as before.  The new session hooks are behind `session_on()`, and
    the stop checks are behind `window_has_stops()`.
  * Speed, 3 rounds against lib-next:
    * `-x 5000` on msqueue: 4.3–4.9 s on both.
    * `-x 5000` on treiber: 4.1–4.8 s vs 4.8–4.9 s.
    * `-g` on treiber: 30–35 ms on both.
    * `-g` on twophase: 680–750 ms on both.
  * Results (bug counts and TruSt counts) are identical.
* **Determinism.**
  * `test/hybrid/twice.py`: 14 replies, the same both times.
  * My own sessions, saved and replayed twice: the output is identical apart from the
    directory paths.
  * Sessions saved over the socket replay with `--session-file` and every expect holds.
* **Continue lands where it claims.**
  * Test: for every window execution K, `continue K`, then compare the `state` hash with
    the `expect-hash` in `wK.scr` (contcheck.py).
  * Windows tested:
    * twophase `at=twophase.c:58`: 256/256 match.
    * treiber, no stops: 16/20.
    * msqueue `events=4`: 20/28.
    * msqueue `at=msqueue.c:60 at=msqueue.c:35`: 57/162.
  * **Every mismatch is a pruned execution** (major 2).  Every complete, blocked and buggy
    execution lands exactly.
* **Malformed commands.** I sent unknown commands, negative, zero, overflowing and
  non-numeric arguments, and out-of-range state, window and execution numbers.  I sent
  `pick` with garbage, an unrunnable thread or a bad rf, `run_until` with no condition,
  bad stops, 9 `at=` stops, unwritable record/save paths, `replay /etc/passwd`, and lines
  of 3 KB to 20 KB.  Every one got exactly one reply and the session went on.
* **Disconnects.**
  * A client that closes while the session waits for a command: the runtime exits
    (status 0) at once.
  * A client that closes in the middle of a line: the runtime also exits at once.
  * A client that closes during `random 20000`: the runtime finishes the command first (it
    notices at the reply), so a client that times out leaves a busy process until the
    command ends.  This is minor 9.
* **A program that crashes or exits.** crashy.c segfaults or calls `exit(7)` depending on
  what it reads.
  * `random`, `run_until bug`, `run_until end`, `window` + `explore` and `continue` into
    buggy and complete ends all behave.
  * Randomized execution from an ended state is refused cleanly.
* **Long sessions and memory.** The per-window driver leak is not a problem in practice.
  * 400 × (`restore`, `window events=4`, `explore`) on msqueue (8,800 window executions):
    the child's RSS stayed at 25.6–25.8 MB, and the whole run took 9.3 s.
  * 40 × 256-execution windows on twophase (10,240 executions): RSS stayed at
    26.2–26.5 MB.
  * Disk is the real cost: that session left 10,242 files (41 MB) in
    `/tmp/c11tester-session-*`, which nothing cleans up (minor 1).

## Majors

### 1. After `explore`, the cursor is not where the replies say it is

After an `explore` (whether a budget stopped it or it ran out of executions), the session
often serves commands at the end of the window's last execution, not at the window's
state.  The `explore` reply nevertheless says `"state":S,"ended":false`.  Then:

* `state` labels the view `"state":S`, but it shows `"mode":"window"`, the window
  execution's threads (`"status":"stopped"`) and its hash.
* `explore N` again (the resume that the doc describes as "`explore 100` twice explores
  200") fails with a message that contradicts itself: `the cursor is not at window 1's
  state (state 1): restore 1 first`.
* `random`, `step` and `window` fail with `the execution has ended here (restore an earlier
  state)`.

Whether this happens depends on how the last window execution ended.  On treiber at the
same state:

* `events=1`, `events=2` and the window with no stops: `random` works.
* `events=3`, `events=4`, `events=6` and `at=treiber.c:42`: `random` fails.

`restore S` always recovers, and the failed commands are not logged, so saved sessions are
not affected.  Still, the protocol misreports its own cursor, and the documented resume
does not work.

Reproducer (msqueue = test/hybrid/msqueue.c, seed 11):

```
run_until at=msqueue.c:35
window events=4
explore 10      -> ok, exhausted=false, "state":1,"ended":false
explore 10      -> error: the cursor is not at window 1's state (state 1): restore 1 first
state           -> "state":1 ... "mode":"window", thread 2 "stopped"
random 5          -> error: the execution has ended here (restore an earlier state)
restore 1
explore 10      -> ok, executions 20 (the resume works only after restore)
```

Fix: after the explore reply, re-run the cursor (as `random` does), or serve with
`atEnd=false` at the window's state.

### 2. `continue K` to a pruned window execution lands elsewhere, and saved sessions cannot tell

The `outcomes` list offers a pruned group (an inconsistent graph) with an example and a
script.  `continue K` to such an execution:

* replies `"ok":true` with a `"warning":"diverged at step 21 ..."`;
* lands in a state whose hash is not the window execution's (8/8, 4/4 and 105/105 of the
  pruned executions in the three windows above);
* goes on at random from the point of divergence.

`save` drops the warning.  The expect line, `state=2 step=21 ended=false`, holds whether
or not the replay diverged, because `step` is the script's length.  `expect` also has no
way to check that a key is absent.  So the saved session replays as "0 failed" while its
`continue 7` is not the end of window execution 7.

Reproducer (b_msqueue/pr.session):

```
run_until at=msqueue.c:35 ; window events=4 ; explore ; continue 7 ; random 20 ; save pr.session
continue 7  -> {"ok":true,...,"from_execution":7,"warning":"diverged at step 21 (line 32): 3.2 is not a candidate ..."}
C11TESTER=--session-file=pr.session ./msqueue  -> session: 5 commands, 5 expects, 0 failed
```

Fix options:

* refuse `continue` to pruned executions (and leave them out of examples);
* and/or make `save` write `diverged=true/false` (a field in every cursor-move reply) into
  the expect line.

The same applies to the seq_cst divergence that the doc's Limitations section describes.

### 3. `pick` silently truncates its step list at 1023 characters

cmd_move copies the steps into `char extra[1024]` and stops at the end of the buffer
without saying so.

* If the cut falls between steps, the cursor lands on fewer steps and the reply is
  `"ok":true`.
* If the cut falls inside a step, the reply is a confusing parse error.

An LLM that pastes the `recent` lines from `state` back into `pick` gets there with
roughly 70 steps.

Reproducer (gate15/picktrunc.py, msqueue): I took 70 steps from `state 200` and sent
`pick` with the first 40 steps, padding, and the other 30, about 1,300 characters in all.
The reply was `{"ok":true,"cmd":"pick","state":2,"step":40,...}`.

The session line buffer has the same kind of limits: lines are truncated at 2,047
characters, and above 8 KB the head of the line is dropped and the tail runs as a
command.  Fix: size the buffers to the line, and return an error for anything too long.

### 4. Saved sessions cannot pin which bug was found

The auto-written expects pin counts and cursor fields:

* `explore`: `ran complete blocked pruned buggy exhausted groups`;
* `continue`: `state step ended outcome`.

They never pin the bug message.  You cannot add it by hand either, for these reasons:

* `expect` splits on spaces, so `expect bug=Segmentation fault` and every
  `Program has hit assertion in file ... at line N` can never match.  Quotes and `%20`
  don't help (shown in u/ml.session).
* `expect` checks the **last reply sent**, not the last logged command.  An `expect`
  added after an auto-written expect line checks `{"ok":true,"cmd":"expect"}` and fails
  with "no such field".  This contradicts doc/session.md ("the last logged command's
  reply").
* The `continue` reply has no `bug` field, only `outcome`.  `expect` finds the first
  `"key":` anywhere in the reply, nested ones included, so `expect outcome=...` after a
  `random` matches `groups[0].outcome`.
* Interactive `expect` commands are not saved.  Only a hand edit with `state` +
  `expect bug=OneWord` works.

Mutation results on the usability program (u2/stack.c, u2/stack.session):

| mutant | saved session |
|---|---|
| m1: fix the ABA (tagged top), same lines | **fails** (`buggy: got 0, want 1`; continue `ended: got false`) |
| m2: one blank line at the top | fails (`step: got 69, want 70`; `prefix_events`) |
| m3: warm-up loop 6→7 iterations | fails (`step: got 83, want 70`) |
| m5: `fetch_add`→`fetch_sub` on an unread counter | passes (behaviour unchanged: correct) |
| **m4: `assert` replaced by a null-pointer store (Abort→Segmentation fault)** | **passes** |

On treiber the same pattern holds: the fix fails the session, a weakened assert fails it,
and a crash in place of the assert passes.  The counts pin a lot; with exact randomized execution counts
a different bug is unlikely to match by chance.  But in small windows (1 buggy execution
out of 4–6), a regression that swaps one bug for another passes.

Fix: write `bug` into the expect lines (explore: the buggy groups' messages; continue and
run_until: `bug=`).  Also let `expect` take quoted values, check only top-level keys, and
check the last logged command's reply as documented.

## Minors

1. The default session dir `/tmp/c11tester-session-XXXXXX` is never removed; one session
   with 10k window executions left 10,242 files (41 MB).
2. In `run_until at=FILE:LINE`, `at=` matches only the innermost position.  A call site of
   an inlined function (`stack.c:66`, `push(3)`, which shows as `stack.c:15 @[ stack.c:66 ]`)
   never matches; the session runs to the end with `reached:false`.  The doc mentions -O1
   line-0 actions but not inlining.
3. `expect` with no arguments passes.  `expect foo` (no operator) prints garbage from past
   the argument's terminator (`want /passwd`): an out-of-bounds read in cmd_expect.
4. `pick 1 rf=9.9` on a step with no read is accepted silently.
5. `random N` and `explore N` cast `long long` to `int`, so huge values wrap.
6. `replay`/`record` log absolute paths, often into the temporary session dir.  A saved
   session that uses them stops working once that dir is gone.  It fails loudly; the doc
   does not mention it.
7. Program arguments are not saved in the session file, and the doc does not say they
   must be given again.
8. In `--session-file`, a command that fails (`"ok":false`) without an expect line after
   it (`record`, `save`) is not counted as a failure.
9. A client that disconnects is noticed only when the current command replies, so a
   `random 1000000` keeps running.
10. c11session.py: `close()` does not close `rfile`, so the socket stays open after a
    client error.  `p.kill()` kills only the top process, not the forked execution
    process.
11. `test/hybrid/__pycache__/c11session.cpython-314.pyc` is committed.
12. The doc does not explain why Treiber/CAS-loop window executions show as "blocked"
    (`T2:blocked@treiber.c:23`, which is -g's spin-assume).  9 of the 20 executions in
    the no-stop treiber window are blocked, and a newcomer reads that as a deadlock.

## Constraints (by design, worth knowing)

* Saved sessions pin exact step counts and line numbers, so any change to the shape of
  the code (one blank line, one more loop iteration) fails them.  They are tied to one
  build of one program version.
* The window machinery prunes heavily: 105 of 162 msqueue executions with two `at=`
  stops.  This is gate-14 territory, but every pruned execution becomes a `continue`
  trap (major 2).
* Executions where some thread hit a stop count as `complete` before the
  assume-blocked/deadlock checks run.  So a real deadlock among the threads that did not
  stop is not reported in a window with stops.

## Usability test (done myself, using only doc/session.md and c11session.py)

**Programs.**

* u/treiber.c: a Treiber stack over an index pool.  T1 pops once; T2 pops, increments a
  noise counter, pops, and pushes the first node back.  The ABA bug makes a node appear
  twice.  Plain randomized execution finds it in 5/2000 runs (0.25%).
* u2/stack.c: the same stack after a 3-thread warm-up phase.  Randomized execution finds it in about
  0.4–0.8% of runs.

**Transcript** (abridged: treiber, seed 5):

```
> random 300                                  < runs 300 complete 300 buggy 0
> run_until at=treiber.c:27 thread=2        < state 1 step 22 reached true   (T1 about to CAS in pop)
> state 30                                  < T2(thr 2) next "cas-read acq_rel ... treiber.c:27", T3 next rmw at :41; recent shows T3 already popped node 0
> random 200                                  < 200 complete, 0 buggy          (randomized execution from right there still misses it)
> window                                    < window 1, prefix_events 32, threads 3
> explore                                   < ran 4: complete 0 blocked 2 pruned 1 buggy 1;
                                              bugs[0]: "Abort", reads "T2: treiber.c:27=0; T3: ... :27=1 :15=2 :17=2"
                                              -> T1's CAS read 0 written by T3's push: the ABA, found in 4 executions
> continue 3                                < state 2 step 42 ended true outcome buggy
> state                                     < bug "Abort", recent = main walking the corrupted stack
> random 5                                    < error: the execution has ended here (restore an earlier state)
> restore 1 ; continue 1 ; random 50          < 50 complete
> save t1.session                           < commands 8
$ C11TESTER=--session-file=t1.session ./treiber  -> 8 commands, 8 expects, 0 failed (twice, identical)
```

For stack.c (u2/hunt.py, seed 21), I did the same thing through the Python library:

* `random 100`: 0 bugs.
* `run_until at=stack.c:27 thread=5`, then `random 100`: 0 bugs.
* `window`, then `explore`: 6 executions, 1 buggy.
* `outcomes match Abort`, then `continue 6`: ended, buggy, `state` shows `bug: Abort`.
* `save`: wrote the regression session.

The mutation results are in the table under major 4.

**Friction, in the order I hit it:**

1. The doc never says how to build the program: `-fpass-plugin`, `-lmodel`, and
   `LD_LIBRARY_PATH` or the client's `lib=`.  I copied the steps from run.sh.
2. Thread numbers have to be inferred (main = 1, then creation order).  Threads appear in
   `state` only once they exist, so `thread=5` needed a look at a later state first.
3. `run_until at=stack.c:66` (the `push(3)` call in main) was never reached: an inlined
   call site (minor 2).  I had to target the callee's line plus `thread=`.
4. Mutants built from another file name (m_same.c) fail every `at=`, because the file name
   is part of the match.  Mutants must keep the file name.
5. After `explore`, `random`/`window` sometimes fail while the reply says I am at state 1
   (major 1).  `restore 1` fixes it, but nothing tells you that.
6. Half the window outcomes were "blocked", with `T2:blocked@treiber.c:23`.  It took
   knowledge of GenMC's spin-assume to see these are not deadlocks (minor 12).
7. `outcomes` offers the pruned group with an example script, and continuing to it gives
   a warning I could easily have ignored (major 2).
8. I wanted the regression test to say "the bug is the duplicate-node assert".  I could
   not express that.  `expect bug=...` works only for one-word messages and only after a
   `state` that I add by hand.  Adding a second expect after a saved one fails with "no
   such field" (major 4).
9. `continue K` onto a buggy end is a dead end (`random` there is refused).  That is
   reasonable, but the tutorial's "continue then randomized execution" pattern only makes sense for
   non-ended executions, and the doc doesn't say so.

**Verdict on LLM use.** Yes, an LLM can find bugs with this.

* The JSON replies are compact and self-describing.
* `state` gives `FILE:LINE` and the next action for each thread, which is exactly what is
  needed to choose `run_until at=... thread=...` and window stops.
* `outcomes match` with `reads` text lets a model grep for the interleaving it
  hypothesised.
* Determinism is solid, so a model can re-run and bisect its own sessions.

On both test programs, a window at the right point found the ABA in 4–6 executions,
while 100–300 randomized runs from the same point found nothing.  The things most likely to
mislead an LLM are the cursor misreport after `explore` (major 1), the `continue` to a
pruned execution (major 2) and the silent `pick` truncation (major 3).  Saved sessions do
catch fixes and shape changes, but not bug substitution (major 4).  All four are small,
local fixes.
