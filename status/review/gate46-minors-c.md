# Gate 46: minors batch C (agent surface), `git diff 7ee410a..minors-c`

Reviewer scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate46/
(dl.py, dl3.py, oldstore.py, heap.py; the old python is in oldpy/, taken from 7ee410a).

## Runs (CDSPASS=lib-next/libCDSPass.so, TMPDIR short)
- regress: 1561 passed, 0 failed (in 4 shards: 397+408+414+342).
- fork-replay: 54 passed. window-scripts: 53 passed.
- test/hybrid: store-verdicts, scene-store, persist, mcp-client, e2e-agent and twice all ok. describe-sync: 45 commands, ok.
- Old-store compatibility: I built stores with 7ee410a's python and lib-next's libmodel. The programs were the TRAP
  (assert), ADDR (heap pointers) and RACE (global race) programs from store-verdicts. Each store has a scene, a window
  result and a scene reached by `continue K`. I then checked them with the new python, once with lib-next's libmodel
  and once with the branch's. Every result is `same` and every window scene is `exact`. The `continue` scenes are
  `re-found` ("hold X: thread has finished"), but 7ee410a's own python does the same, so this predates the branch.

## Majors

### M1. A program edit is labelled "tool changed", and `map check` and `regress` report no change
`recheck` sets `tool changed` when only blocked, pruned, stalled, incomplete or too-long groups differ, the bugs are
equal, and the result's libmodel differs. It never checks whether the program's build also changed. The scene's
`_load` knows this (`build_changed`), and `w['build']` has the program fingerprint for `_build.compare`, but neither
is used. `tool changed` does not set `changed`, and cli.py's junit does not count it as bad. So an edit that changes
synchronization is waved through whenever libmodel was also rebuilt, which on this project is most of the time.

Reproducer (scratch dl3.py: real libmodels, nothing faked):
1. The program has threads `ta` and `tb`. Each locks m1 then m2 and stores to x.
2. A session with lib-next's libmodel: `run_until ta: enter=ta & tb: enter=tb`, `scene save start`,
   `window threads=ta,tb`, `explore`. It gives 4 groups: complete, 2 blocked@mutex and pruned.
3. Edit: `tb` no longer takes either lock. Rebuild.
4. `map check` with the branch's libmodel. The scene is `re-found` with `build_changed: [binary's code, dl.c]`.
   The result is `tool changed`: "only groups that did not end ... differ; 3 outcome groups gone", with
   `note: executions 5 -> 1 (the same outcome groups)`. `changed` is **False**.

dl2.py shows the same thing with the store-verdicts trick (a faked libmodel id). When `tb` instead takes the locks in
the other order, the deadlock is a bug and the result is correctly `changed`. So the hole is edits that only add or
remove blocking: removed locking, a new spin that never ends (blocked by spin-assume, or too-long), a new wait.

Fix: say `tool changed` only when the program's fingerprint is unchanged (`_build.compare(w['build'], b.fingerprint)`
is empty, or the scene is `exact`). Otherwise the result is `changed`.

### M2. The script cap removes the oldest states first, which breaks `Session.branch()` and DFS backtracking
`scripts_trim` drops states in id order and keeps only state 0, the cursor and states in a kept slot. A backtracking
client (`with s.branch():`, as in choice-dfs.py) returns to its ancestors, and those are exactly the oldest states. Once
the search passes the cap and its depth exceeds `--keep-states`, `restore` of an ancestor is refused and the search
dies with SessionError. Before this branch the same search ran to completion, at a disk cost. With the default 100000,
the 565k-state choice-dfs that motivated the cap would now fail on any program deeper than the keep-states setting.

Reproducer:
- `C11TESTER_SESSION_SCRIPTS=50 test/hybrid/choice-dfs.py --keep-states 4 test/hybrid/choice/iriw.c` raises
  `SessionError: restore 19: state 19's script was removed`. `--keep-states 0` fails the same way.
- Without the cap, `--keep-states 4` passes: 16 graphs, 16270 nodes.

Fix options:
- Trim the newest states that are not ancestors of the cursor first.
- Or let a dropped state be restored from its nearest kept ancestor's script plus its steps.
- Or exempt the cursor's ancestor chain.

Bug scripts are safe:
- random bug scripts are not counted;
- a window's group examples are kept, so `result save` and `bug save` still get their scripts;
- c11tester-steps prefix files are never removed.

Every refusal says why; nothing fails silently.

## Minors
- m1. Saved window groups now hold named `bug`, `bug_id` and `site`, but `verify_bug` compares them with the live,
  raw message (`_bug_id(raw)`). Two cases no longer match: a heap race id `heap(T2:writer#1)` (now
  `heap(main/writer@…:writer#1)`), and a crash "at 0x…" inside a global (now `&sym`, live `ADDR`). Either can turn
  "present" into "not reproduced" for a lost scene's or a finish's bug. Today this is narrow, because randomized execution never
  makes a race a bug, but fix it by naming the live side too.
- m2. `$C11T_STORE` changed meaning. A store already at `$C11T_STORE/store.json` (the old layout) is silently
  ignored, and new scenes go to `$C11T_STORE/PROG`. There is no fallback and no warning. Suggest using the old layout
  when `$C11T_STORE/store.json` exists, or at least warning.
- m3. `$C11T_STORE/PROGRAM` keys on the basename only. Two programs both named `test` or `main` share a store:
  `remember()` overwrites `store.json`'s program, and a scene name like `start` overwrites the other program's scene.
  This is better than before (everything shared one store), but the collision is silent. A short hash of the
  directory in the name would avoid it.
- m4. `c11t.stop_all()` now stops only the calling process's sessions. Doc comment `python/c11t/__init__.py:31-32`
  still says "A later script: ... c11t.stop_all()". The persistent-session pattern ends its sessions from a later
  script, and that call now quietly returns `[]` and leaves them running until the idle timeout (1 h).
- m5. `race_count` past `RACE_LIST_MAX` (8) counts every repeat as a new race (datarace.cc race_noted), so
  `race_count` overstates the number of distinct races.
- m6. The MCP `map check` now returns `{job, status: running}` after 60 s by default, where it used to block.
  Old MCP clients that expect a summary need `wait=` large or `job=N`. This is documented in the tool schema, and
  no in-repo client breaks.
- m7. The MCP `map` with `session=` now attaches with `readonly=True`, and that sends `control release` if this attach
  got control. Harmless with MCP's connect-per-call, but a surprise if a client relied on keeping control.
- m8. Some test still leaks `/tmp/c11tester-session-*` dirs with one or three `.scr` files, in a 3 s pattern. Four
  appeared during this run (16:46-16:47), and the same pattern shows at 15:59, 16:19 and 16:40 from other runs.
  This predates the branch. I left them, since their owner is uncertain.

## Constraints / checked, no finding
- `group_key` for new results equals `_Namer.key` of the live group by construction: `named_group` applies the same
  `text()`. Offsets inside a symbol are kept (`sym+0x4`), so two addresses in one symbol do not collide. Unresolved
  addresses all become `ADDR`, as before. Old results with `key` strings still recheck `same` (above).
- Store paths without `$C11T_STORE`: unchanged. Old `store.json` files without `store_abs` are detected as not moved.
  A copied store refuses the original tree's binary (StoreError), as intended.
- Spilled `prefix` lines: scene save expands them. A stored script that still has one raises StoreError, and the scene
  is `lost` with a hint. The old code was also lost there, because the file was gone.
- Holds:
  - Ended states drop finished threads' holds.
  - An immediate hold replies `held:true`.
  - No regress, fork-replay or hybrid transcript changed.
  - Documented in session.md.
- Observer ring: jobs from the controller and from observers live in separate rings indexed by id. An unread
  controller reply is now evicted only by a controller job 64 ids later. Before, any job 64 ids later evicted it, so
  this is strictly better. `wait` without an id falls back to the latest non-observed job, so a later script still
  collects a dropped script's job.
- Merge with minors-a in session.cc: no combined hunks. 78a82de's random `too_long` expect agrees with the reply,
  which has `too_long` only when it is above 0. `new_state`'s hold filter and `cursor_fields`' `scripts_note` and
  `race_list` are independent of minors-a's edits.
- `parse_int` is now limited to int. Every caller I checked is an id, count or limit. Seeds, addresses and expects
  use `parse_ll` or `strtoull`.
- The MCP schema and describe-sync agree (`budget` on map). Session.map, Program.map_check and the cli flags are
  additive.
