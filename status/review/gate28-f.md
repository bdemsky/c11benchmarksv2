# Gate 28: F review (scenes and results on disk, robust replay, map check, regress)

Branch agent-f in wt-f, `git diff 92ebe75..agent-f` (head 5733eea; next merged at 6f7a65b). This is the only review this diff gets.

## Verdict

**Not ready as a regression oracle; the plumbing is good.**

What works:
- The runtime part (`path`, `seq=`, `line` in outcomes) is clean. It changes nothing in randomized execution or `-g`.
- Store writes are atomic (mkstemp + replace, files 0600).
- Moving the tree, paths with spaces, a missing program and a scene search that never succeeds are all handled. A failed search is bounded (about 24 s per lost scene on a toy program).
- The author's hashtable demo reproduces.

The problem is that a **`re-found` and a `same` can be false without any warning**. Six majors follow:
- **M1:** re-anchoring silently picks the wrong line, as `moved` or even `same`.
- **M2:** a scene reached by `step N`, `continue K` or `pick` is "re-found" in whatever state the same numbers now reach.
- **M3:** outcome-group keys collide (heap `ADDR`, multiplicity, bugs without a location), so `same` hides real changes.
- **M4:** `c11t.thread()` objects collapse as dict keys. It is worse than reported: the end point goes to the wrong thread. The guide teaches the pattern.
- **M5:** `map check` silently reverts a scene saved while it runs.
- **M6:** a hand-edited scene's commands run verbatim. `save PATH` writes outside the store.

The default `update=True` (a session's `map check`, `Program.map_check`) then writes M1's wrong line into the scene for good. From then on, every check says `exact`.

Usability gap (not silent, but it defeats the purpose): the most natural fix makes the regression test `lost`, not "bug gone". Fixing the memory order on the line the scene holds at does this, and so does fixing a bug found by randomized execution (U1, U2).

All reproducers are in `scratchpad/gate28/scripts/` (`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate28/scripts/`). They import `common.py`, which builds with lib-next's plugin and runs with wt-f's libmodel. The base program is `trap.c` (in `../trap/`):
- writer: `x=1` at line 9, `y=1` at line 10, `x=1` at line 11, `flag=1` relaxed at line 12;
- reader: `f=flag` acquire at line 18, `v=y` at line 19, `if (f) assert(v==1)`.

## Test results (all my runs finished; no processes, sockets or registry entries are left)

| check | result |
|---|---|
| `test/regress/run.sh`, full, CDSPASS=lib-next | **1006 passed, 0 failed** (baseline 1005 on 92ebe75, plus session-path.c) |
| `test/hybrid/fork-replay.sh` | **35 passed, 0 failed** |
| `test/hybrid/scene-store.py` (lib-next) | **33 ok, 0 FAIL** |
| Randomized execution, `-x 300 --seed=7 --epoch=1e12:1e12`, wt-f lib vs wt-next (92ebe75) lib: ht, msqueue-bug, msqueue, twophase | Identical, apart from libmodel paths in backtraces |
| `-g`, same four binaries | Identical, apart from libmodel paths |
| Randomized execution throughput, `-x 3000`, 3 interleaved reps | ht 3.775 vs 3.785 s; msq 2.859 vs 2.876; twophase 2.458 vs 2.463. **Within 1%.** |
| regress on a 50-scene store (50 scenes, 50 windows; toy program) | 1.0 s, exit 0 |
| `map check` with one lost scene (20k-step thread, tries=5/50/500) | 7.0 / 8.5 / **23.7 s**. Bounded. |
| MCP `map` with no session | Works. ping is answered while it runs (tools/call runs in its own thread). The call itself takes 24 s. |
| Tree moved (store + program + source), path with spaces | Works. `exact` until rebuilt; after a rebuild everything is `re-found` (m6). |

## Majors

### M1. Re-anchoring silently picks the wrong line

**Reproducer A** (`trap1.py DIR edit11`).
- Scene `writer: at=trap.c:11 & reader: at=trap.c:18`, saved. Window `threads=writer,reader` explored (bug found). `map check`: exact, same.
- Edit line 11 (the point's own line, as a fix would) to `atomic_store_explicit(&x, 2, ...)` and rebuild.
- `map check` → `{"status":"re-found","how":"commands","anchors":{"moved":{"trap.c:11":"trap.c:9"}}}`, window `same`.
- The writer is now held **before** `y=1` and the first `x=1`: a different scene. The only trace of this is a `moved` entry, which reads like a benign line shift.

**Reproducer B** (`trap1.py DIR movefn`).
- Move the second `x=1` into a new `helper()` and call it from writer.
- Result: `re-found`, `moved: trap.c:11 -> trap.c:14`. Line 14 is writer's *first* `x=1`; the real line is now in `helper` at line 9.

**Unit table** (`anch.py DIR`; `anchor.make_anchor` then `re_anchor`; the expected answer is marked in the edited text):

| edit | result | verdict |
|---|---|---|
| overloads `work(int)` / `work(long)` reordered (same length) | `same`, line 3 | **silently wrong** (now in the other overload) |
| two thread lambdas in `main` reordered | `same` | **silently wrong** (all lambdas are `main::lambda`) |
| `template<> put<int>` / `put<long>` reordered | `same` | **silently wrong** |
| function split, the line moves to `g()`, a duplicate stays in `f` | `moved` to the duplicate | **silently wrong** |
| the named line edited, a duplicate in the same function | `moved` to the duplicate | **silently wrong** |
| duplicates in one function, 3 lines inserted between them | `ambiguous`, nearest offset → the wrong one | wrong but reported (candidates listed) |
| macro-generated functions, invocations reordered | `moved` | correct |
| macro body edited (the debug line is the invocation) | `same` | correct |
| functions with distinct names reordered | `moved` | correct |
| one-line in-class methods `A::push` / `B::push` swapped | `moved` | correct |
| two lambdas in one function swapped | `moved` | correct |
| loop unrolled by hand | `same` (first copy) | acceptable |
| file renamed | `lost: x.c is no longer a source file of the program` | lost, with a reason |
| renamed function (author's demo) | `lost`, names the new function | correct |

**Why.**
- `re_anchor` treats a unique text match inside a function *of the same name* as `moved`, even when the old slot (same offset) now holds an edited version of the line.
- Function identity is the bare qualified name: no parameter types, no lambda ordinal, no template arguments.
- `_refresh` with update then rewrites the description with the wrong line. The next check says `exact`, and the history shows a plain `re-found`.

**Fix.**
- Put the parameter-token signature, and the lambda's ordinal within its parent, into `func`.
- If the old offset in the same function holds a line whose text changed, and the text is found elsewhere, return `ambiguous` (or `lost`), never `moved`.
- Report `moved` with the text and the function on both sides.
- Do not auto-update a scene whose anchors are `ambiguous`, or `moved` to a line that is a duplicate.
- Prefer, as an extra check, the saved per-thread positions at the scene (M2's fix).

### M2. `step N`, `continue K` and `pick` scenes are "re-found" wherever the numbers now lead

**Reproducer, continue** (`cont.py DIR 4`).
- Window at scene w11. Executions: 1 (f=0,v=0), 2 (0,1), 3 (1,0, bug), 4 (1,1). `continue 4`, then `scene save cont4`.
- Edit the reader to add a relaxed `x` load after the flag load, and rebuild.
- `map check` → `cont4: re-found, how: commands`.
- The trace at the loaded scene reads `flag -> 0, x -> 1, y -> 1`. The saved scene was `flag -> 1, y -> 1`: a different execution.
- `continue 3` (the bug) comes back `lost` only because the new execution 3 does not end with a bug.

**Reproducer, step** (`step.py DIR`).
- `step 9`, then `scene save stepped`. Threads: the writer has finished; the reader is at trap.c:18.
- Insert one line in writer and rebuild.
- `re-found`. The writer is now at trap.c:13 (not finished), the reader at :19.

**Why.**
- `_by_commands` accepts a scene whenever its commands "succeed". Then `_holds_match` checks only that the named threads are held, and `_end_match` checks only ended/outcome/bug text.
- `step` and `continue K` always succeed, and `explore K` + `continue K` picks execution K of a DFS order that the edit changed.
- `pick` labels (`rf=1.3`) have the same problem.

**Fix.**
- At save, record each thread's position (anchored `at`, function stack, held or not, finished). Re-found must match them; otherwise the scene is `lost` (or `unverified`).
- For `continue K`, store the execution's `reads`/`ends` group key and choose the K whose group matches, not the number.

### M3. "same" is judged on keys that collide

**Heap addresses** (`addr.py DIR`).
- Two producers each publish a malloc'd node (release); a consumer reads `top`.
- 3 groups: `27=0x7fffb4000880`, `27=0x7fffbc000880`, `27=0`. The keys are `...=ADDR`, `...=ADDR`, `...=0`.
- Edit `pb` so it never publishes (`if (a)` around its store) and rebuild. Now there are 2 groups.
- `map check` → **`same`**, `what: []`, while `executions: {before: 3, now: 2}`.
- `_compare_groups` compares *sets* of keys, so a lost group whose key collides with a surviving one disappears. Group counts are never compared.

**Bugs without a location** (`abort2.py DIR`).
- The bug text of an assertion is just `Abort`. Replace `assert(v == 1)` with a call to `check_other(v)`, which fails a *different* assert (trap.c:19, in check_other) in the same interleaving.
- Verdict: **`same`**, `bugs: {before: [Abort], now: [Abort]}`. Its own `explain` says "Abort at trap.c:19 (in check_other)", where it used to say "at trap.c:21 (in reader)".

**Fix.**
- Name heap addresses by allocation site (the runtime knows the malloc's FILE:LINE#k), not `ADDR`.
- Compare multisets (key → count) and report a change in executions.
- Make the bug's identity include the failing location (explain's `at`, or the assertion's frame).

### M4. `c11t.thread()` objects collapse as dict keys, and the end goes to the wrong thread (confirmed, worse than reported)

```
T1, T2 = c11t.thread('writer'), c11t.thread('reader')
d = {T1: c11t.ret('resize'), T2: c11t.ret('get')}   # len(d) == 1: {Thread(None, None): Point('return=get')}
schema.build_line('window', threads=[T1, T2], end=d) -> 'window threads=writer,reader end=writer:return=get'
```

- `Thread.__eq__`/`__hash__` use `name`, which is None for every `thread(query)`.
- The dict keeps the *first key* with the *last value*. So the window is opened with the **writer** stopping at **`return=get`**, and the reader gets no end. The window is mis-scoped with no warning, and its claim states the wrong scope.
- The guide teaches exactly this (doc/agent-guide.md line 192, "Model-check the scene"), and so does test/hybrid/window-demo.py:31.
- With F, the mis-scoped window is also auto-saved as the regression result.
- Scenes given as `{thread: point}` dicts to `run_until` collapse the same way.

**Fix:** compare and hash on `(name, query, id)`, or raise on unhashable query threads. Add a describe-sync style test.

### M5. `map check` silently reverts a concurrent `scene save`

**Reproducer** (`race.py DIR`).
- `map check` with its replay slowed by 4 s, standing in for a long re-finding search. Meanwhile another session runs `scene save w11` with a new description (`at=trap.c:12 & at=trap.c:19`).
- After both finish, the file has the **old** commands (`:11 & :18`). The history ends in `saved`, then `exact`.

**Why.** `_refresh` writes back the record it read before the replay. It does so even with `update=False` when the status is `exact`, because the `live` marker is always rewritten.

**Fix.** Re-read before the write and skip it (or report) if `updated` changed (compare-and-swap on `updated`/mtime), or use a per-scene lock file.

### M6. A hand-edited scene's commands are replayed verbatim; `save PATH` writes outside the store

**Reproducer.**
- Append `{"line": "save /…/gate28/pwned.session"}` to a scene's `description.commands` and change `build.text` so the description path is taken.
- Run `c11t regress DIR`. It reports `changed: false`, and `/…/gate28/pwned.session` is written.
- `replay PATH` lines read arbitrary files the same way.

**Why it matters.** It breaks E2's rule that nothing is written outside the store. Stores are meant to be checked in and run by `regress` in CI, and a reviewer reads a 4 KB JSON diff far less carefully than code. (store.json naming the program to run is inherent to regress; scene commands writing files is not.)

**Fix.** Allow only the command words that `path` can produce (hold, release, run_until, step, window, explore, continue, pick, and replay with an embedded `script`). Refuse anything else as a `lost` reason.

## Usability gaps that defeat the purpose (not silent)

- **U1. Fixing the line the scene names makes the scene `lost`, not "bug gone"** (`msq4.py`). On msqueue-bug, the newcomer flow holds the producer `at=msqueue-bug.c:37`, the relaxed CAS that `explain` says to fix. After the fix (`relaxed` → `release` on that line), `map check` → `lost: the line `if (...memory_order_relaxed,` is no longer in enqueue`, and both windows are `lost: its scene is lost`. Fix:
  - match an edited line as `edited` when it sits at the same offset in the same function and differs only in memory-order or other literal tokens, with the old and new text in the reply;
  - meanwhile, the guide should say: anchor scenes with `enter=`/`in=` points, or at lines you will not edit.
- **U2. A bug found by randomized execution can never come back as "bug gone"** (`msq5.py`). `replay e43.scr` then `scene save` stores `replay SCRIPT`. After the fix the script diverges ("the write it names cannot be read here"), which is evidence of the fix, but the verdict is `lost`. The reason also cites a deleted temp file (`/tmp/c11t-scene-…/scene-2.scr`).
- **U3.** In msqueue-bug the assertion is in `main` after the joins. A window freezes `main` and so never sees the bug: the saved result has `bugs: []`. Adding `main` to the window stalls on the frozen second producer. So the guide's scene → window → result flow cannot capture bugs that are checked at the end of main. That class is common, and it is where randomized execution found this bug.

## Minors (one line each)

- m1. A truncated scene JSON: `map check` raises a raw `JSONDecodeError` (Python, `s.cmd('map check')` and `scene load`) instead of an error reply naming the file. `map show` and `scene list` silently omit the scene. One bad scene (`KeyError: 'state'`) aborts the whole store (regress exit 2) and the other scenes go unchecked.
- m2. A scene saved after `continue K` that ends mid-window never replays `exact` on an unchanged build. `_exact` re-applies holds to finished threads ("hold …: thread 3 has finished"), falls through to `re-found`, and the reason talks about a hold.
- m3. `_by_search` adds `strategy=steer` only if no word starts with `at=`. Every scene with an `at=` point therefore searches with `random`, which is weaker than its own command's 200 steer tries (visible in hang.py's reasons).
- m4. `result_save` does read-modify-write on results/NAME.json with no lock. Two sessions exploring windows at the same scene can lose one window's result.
- m5. `regress` without `--update` still rewrites every exact scene's file (the `live` pid/start). A checked-in store goes dirty on every run, and `live` is machine-local data in a shareable file.
- m6. The fingerprint is keyed by absolute source paths. A moved tree, or a CI checkout at another path, is never `exact` after a rebuild ("…/t-cont4/trap.c (gone)", "… (new)"). Key it by path relative to the store or by base name.
- m7. `Store.program()` falls back to `program_abs`. A copied store whose relative program is missing silently checks the *original* tree's binary. Seen: `map check --store` on a copy used `t-cont4/trap`.
- m8. `$C11T_STORE` is one directory for every program (no PROGRAM subdirectory). Scenes of two programs mix, and store.json's program is overwritten by the last saver.
- m9. `map_check(timeout=)` is accepted but unused. There is no per-scene time budget, and MCP `map` is not a job. About 24 s per lost scene on a toy program, minutes on real ones.
- m10. `executions` before/now differing (3 → 2) is not listed in `what`.
- m11. `scene save` after an unmet `run_until` saves the start with only a warning. `map check` then calls it `re-found`.
- m12. Every one-shot `Session` still leaks `/tmp/c11session-*/run.log`. This predates F (15a2e00, E2's package): `close()` runs `rmdir` on a directory that still has run.log in it. It is still live on agent-f: `with prog.session()`, `Session().close()` and `Program.scene` (success path) each leaked one dir in leak.py. F fixed only map_check and Program.scene's failure path. This explains the ~1040 dirs.
- m13. `auto_result` parses every scene JSON after every `explore` (`_known`): O(store size) per explore.
- m14. A partial-budget result (`explore N`) is rechecked as the first N executions in the new DFS order, so it reports `changed` noisily after any edit.
- m15. describe.cc and session.py comments call the module python/c11t/store.py; the file is storage.py.
- m16. A result file is 150 KB for one 74-group window (msq). The `key` strings (`complete |  | … | … |  |  |  | `) are unreadable; a dict would read better.
- m17. `moved` entries carry no text or function, unlike `ambiguous` (this is the M1 signal an agent would need).

## Constraints

- C1. `re-found` counts as a pass (`regress` exit 0). Given M1 and M2, a pass is weaker than it reads. Until they are fixed, the docs should say that re-found means the commands still ran, not the same state.
- C2. A store command that takes minutes blocks the MCP *call*, but not the server: other requests are answered. Tolerable for small stores; long-running checks need `async`/`wait` or a per-scene budget.
- C3. Store directories follow the umask (775 here); the files are 0600 (mkstemp). That is acceptable: a scene carries scripts but no secrets. Making `.c11t/PROGRAM` 0700 would match E2.

## LLM usability critique (newcomer on msqueue-bug.c, following "Keep what you found")

1. **The guide's flow worked mechanically.** `hold`, `run_until … steer`, `scene save`, a window and `explore` all ran, and `result_saved` appeared by itself. That is nice.
2. **The first natural window hung.** A full window over three whole threads, with no budget, was still exploring after 10 minutes and was killed by my timeout. The guide's example has `end=` points; the agent must know to add them or a budget. A warning on `window` without ends or a budget, when there are more than 2 threads, would help.
3. **The bug was not catchable by a window (U3).** The saved result says `bugs: []`. An agent following the guide gets a regression test that cannot regress.
4. **Fixing the bug at the explained line made everything `lost` (U1).** The reason is clear ("the line `…relaxed,` is no longer in enqueue"), and an agent can act on it: re-set the scene and save. But it learns nothing about the fix.
5. **Verdict text.**
   - `lost` reasons are precise but long. Three attempts are joined by `;` into one 600-character string. A structured `attempts: [{how, why}]` would read better.
   - `moved` (M17) and `same` (M3) look reassuring when they should not.
   - `ambiguous` is good: it lists candidates and the rule used.
6. **Store JSON.**
   - Scenes are readable (about 4 KB: commands, holds, anchors with text and function, the script).
   - Results are large and their keys opaque (m16).
   - `history` and `live` are useful but noisy in a checked-in file.

## The agent API (A1–F) as an LLM bug-finding tool: what is still missing

The pieces are all there:
- named threads and points;
- scenes with holds and steer;
- exhaustive windows with claims;
- the conflict map and its suggestions;
- trace, explain and diff;
- persistent sessions with jobs;
- MCP;
- and now a store and regress.

An LLM can find a bug, explain it in a paragraph with a "Fix:" line, and save it. What still stands between this and the goal of an LLM-driven random/model-check hybrid:

1. **Trustworthy verdicts after edits** (M1–M3). The loop "fix → map check → bug gone" is the payoff of F, and today it is either `lost` (U1, U2) or sometimes falsely `same`/`re-found`. This is the top priority.
2. **Bugs found by randomized execution are not first-class regression tests.** A bug script should be storable as "this outcome is reachable", and checked after an edit by a targeted search (run_until bug, steered by the saved reads), not by exact replay.
3. **End-of-main checks** (U3). A window mode that runs frozen threads, or main, to completion after the window threads finish would let assertions in main count.
4. **A fix-verification command.** For example `verify FIX_SCENE`: re-explore with the scene's threads and report "no execution reaches this outcome now (exhaustive within scope)". This goes with explain's "Fix:" line.
5. **Budgets everywhere.** A time budget on `map check`, `scene load` and an unbounded `window`, as jobs in MCP, with progress.
6. **Python hygiene** (M4, m12): query threads as dict keys and leaked temp dirs are the kind of thing an agent repeats thousands of times.
7. **Mode switching in place** (hybrid vision): randomized execution → hold at a conflict pair → window → back to randomized execution from the window's end works, but nothing yet schedules it. An agent-facing "explore the top K conflict pairs with windows, report claims" macro would turn A1–F into one call.
