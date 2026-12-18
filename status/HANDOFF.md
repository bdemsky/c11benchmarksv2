# C11Tester: status and TODO (handoff)

Updated 2026-12-18. See the latest section below for current work. Read this first. Detail lives in the files it points to.

## Where things are

| What | Where |
|---|---|
| Runtime + Python/MCP | branch `next` in c11tester (remote bdemsky/c11v2), checked out in the main checkout `~/mc/c11tester` (56eaad4); feature branches in `~/mc/benchmarks/wt-*` worktrees |
| LLVM pass | `~/mc/c11tester-llvm`, branch `llvm21` (28ad36f) |
| Current built pair | `~/mc/benchmarks/lib-next/` (libmodel.so + libCDSPass.so). README line 3 records the commit and features. |
| Benchmarks + status | this repo (`c11benchmarksv2`), `status/` |
| Tool issues (TI-n) | `status/tool-issues.md`, the canonical list of bugs and features with state |
| Batched minor findings | `status/minors-backlog.md` |
| Review reports | `status/review/gateNN-*.md`; external review: `status/review/codex-0f91026.md` |
| Design notes | `status/design/`; runtime docs in `doc/` of the c11tester repo (genmc-mode.md §3.1 covers in-process restore) |
| Per-benchmark state | `status/<benchmark>.md` |
| GenMC parity | `status/genmc-parity.md` |
| Interactive (agent) pilot | `status/interactive-pilot.md` |

## Goal and phases

C11Tester as a random/model-check hybrid that LLM agents drive. The phases are:

1. Bugs: fixed and reviewed (done, ongoing).
2. GenMC parity: largely done (see genmc-parity.md).
3. All benchmarks run: done, except TI-47 Halide performance and TI-48 GLib.
4. Interactive model checking: pilot rounds 1 and 2 done.
5. Performance: in progress.

Policies:
- C++20 memory model only; no C++17 mode. Programs that are wrong under C++20 are reported as buggy.
- shared_ptr is assumed correct. No false bugs; misuse must still be caught.

## In flight at handoff (Claude agents; may be partially done)

Branches are not merged. Check `git log` on each.

- **`codexfix`** (worktree `wt-codexfix`, commits ff2ebe8..772f054): done; needs its gate review, then merge.
  - Item 1: windows, standalone `-g` and `--window` report `exhaustive:false` with `reason:"bug-cutoff"`. The other reasons are budget, not-done, replay-loss and prefix-sc. Old expectations that said "exhaustive" for buggy windows were changed on purpose.
  - Items 2 and 4: `--result-file=PATH`, a JSON result channel. `c11t.run_random` and MCP read only that file and report one of these statuses: complete, incomplete, timeout, launch-failed, no-checker-result or malformed. API change: `RandomResult.status` is now that string, and `.returncode` holds the exit code. An explicit `seed=` that conflicts with options raises ValueError.
  - Item 5: truncated MCP replies stay valid JSON, with `truncated`, `cut` and `next`, and carry structuredContent for protocol version 2025-06-18 and later.
  - Item 6: `start` forwards its timeout (default 60 s); a startup timeout raises `StartTimeout`.
  - Tests: regress 1940 passed, 1 failed. The failure, `stop-run-reaped.c`, is timing-dependent and passes when run alone. fork-replay 58/0; e2e-agent, mcp-client and the new `test/hybrid/codex-review.py` pass.
  - Merge order: merge codexfix first, then rebase or merge wide-atomic. Both touch session.cc lightly.
- **`wide-atomic`** is done and awaiting a gate review. Commit both halves together: the runtime and the pass must be updated together.
  - Runtime: worktree `wt-wide-model`, commit 463cae4.
  - Pass: worktree `wt-wide-pass`, commit 336d8f3, built at `wt-wide-pass/build-wide/libCDSPass.so`.
  - What it does: atomics wider than 8 bytes, and libatomic `__atomic_*` calls, get a source-located warning. `-mllvm -cds-unmodeled-atomic-error` makes it an error. A `cds_unmodeled_atomic` hook feeds the runtime summary and the `unmodeled_atomics` session/conflicts field. 64-bit atomics are unchanged.
  - Full run: 1941 passed, 1 failed. The failure, `window-lazy-forgot.c`, also fails with unchanged next and the old pass. It passed in the pre-merge run of 0f91026, so it is likely flaky or load-dependent. Investigate.
  - Minor: `cds_asm_note` doesn't create the model first, so an asm in main before any hook is missed.
  - Modelling i128 for real is estimated at several days, because values are `uint64_t` throughout. Not planned.

## TODO (priority order)

1. Finish and merge `codexfix` and `wide-atomic` (gate review, full regress, then merge per the process below).
2. Re-run `test/hybrid/e2e-agent.py` and `test/hybrid/mcp-client.py`; codex's isolated environment could not.
3. Performance (TI-43 / TI-61):
   - Make `--restore=inproc` the default for `-g` after a soak: the GenMC parity suite and benchmarks with `C11TESTER_RESTORE_CHECK=1`, expecting zero mismatches.
   - Cut the model's own per-execution cost, 90–450 µs against GenMC's ~4.5 µs. Use `C11TESTER_INPROC_TIMES=1` for the breakdown. perf is blocked (`perf_event_paranoid=4`); ask the user to lower it.
   - Restore fewer pages: skip hot pages that didn't change.
   - Phase 2: in-process restore for randomized execution, windows and sessions.
   - First, measure fixed versus per-event cost across the parity suite.
4. Open tool issues:
   - TI-47 Halide performance;
   - TI-48 GLib;
   - store-buffering loss in merged mixed-size blocks (minor).
5. Verify the fix for the brpc WSQ release-sequence bug (pop's `_bottom` store should be release); deferred by the user.
6. Interactive pilot round 3, or scale up (user's choice pending).
7. One big final review that works through `minors-backlog.md`.
8. User items: four leftover `/tmp/c11tester-session-*` dirs (rm was denied; leave them to the user); Looking Glass packages (ask before installing).

## Process (binding)

- One branch per change, from `next`, in a git worktree.
- Every diff gets one independent gate review, written to `status/review/gateNN-*.md`. Fix majors; append minors to `minors-backlog.md`.
- Before merging, on a clean build:
  - `CDSPASS=~/mc/benchmarks/lib-next/libCDSPass.so test/regress/run.sh`, in the foreground: 1935 passed at 0f91026. stop-run-* fail only when run in the background.
  - `test/hybrid/fork-replay.sh` (58 passed).
- Merge with `--no-ff` into next, then rebuild and copy libmodel.so into lib-next via a temp file and `mv`.
  - Update lib-next/README line 3.
  - Update libmodel and the pass together if both changed.
- Push `next` and this repo. Remove the worktree.
- Record new tool issues as TI-n entries in `status/tool-issues.md`.

## Hard rules

- Don't rebuild `~/mc/c11tester` or `~/mc/c11tester-llvm/build` while anything maps them; use worktrees and separate build dirs.
- Run tests under `ulimit -v 8000000` and `timeout -s KILL`.
- Never use strace, `pkill -f` (kill by PID), or a bare `git stash`.
- Harnesses under benchmarks are frozen.
- libmodel must not call the program's mem*/str* functions.
- Never allocate in shared memory during an execution anything whose address can become an action's location or value.
- /tmp is a small-inode tmpfs: cap per-execution recording, clean scratch, and use a short TMPDIR for session tests (AF_UNIX path limit).
- Don't install packages without asking. Delete only files you created. Don't work around denied deletions.
- Keep the user's personal details out of anything sent externally.

## Evaluation (Claude only)

Codex must not run or score evaluations of the tool: no bug-finding experiments, corpora, subjects or scoring. Claude agents run them; the pilot is in `status/bugfind-pilot.md`. Codex may fix the interface problems in `status/codex-fixlist.md`.

See also `status/codex-architecture.md`: maintainability suggestions.

## Gate 64 follow-up on codexfix and llvm21

Independent review pending. No changes to the frozen tool or evaluation.
- #31 52d3791 transfers the exact owned path to the server. The stop/SIGTERM test passed three runs.
- #32 8b18e17 keeps race diagnostics on session cursors. session-pick-races matched 27 replies and five scripts.
- #33 49f4822 pairs with llvm21 ce78e0c. Native volatile yields without synchronization. Gate vspin reported races in randomized execution, -g and -G. All 23 pass IR checks passed.
- #34 ae531d1 recognizes linked queue predecessors and repeated polls with one observed external writer. The cycle remains a suspicion. Both new fixtures passed.
- #35 a85cc9e includes quiet finding capture, a content-addressed witness cache, pending-read protection, short TMPDIR guidance, strict CAS counts and nonzero-exit. model-results and all 24 script-checks expectations passed.

## Window and file follow-up

- #36 codexfix 33d7311. SC no longer treats a composite's triggering read as its predecessor. Window attempts retain their original widths on replay. Use -v for numbered prune reasons. [Controls and exact options](review/codex-window-repros/README.md). CatBoost queue.h:314 completed 4/8, brpc execution_queue.cpp:268 and butex each 3/8 including wait/wake. Budgeted, not exhaustive. No evaluation builds used.
- Separate file gate on codex-file-proxy a196501 includes #36. Experimental bounded Linux file proxies with a single conservative order and no remounts. The AutoRollLogger adapter test reached 111 complete and 147 pruned with matching fork and prefix-replay outcomes and hashes. All 111 completed scripts replayed. Both open/rename orders occurred. Whole-program randomized execution cost 3.665 ms/fork vs 2.415 ms/inproc with MALLOC_TOP_PAD_=1048576, 199/199 fresh comparisons matched in the separate check. Default allocator settings moved brk and forced fallback in the initial run. Windows themselves use fork or replay. This is a one-roll fixture, not full filesystem support.
- #37 confirmed a missed constructor race in a standalone publication example. See the same controls for the reproducer and diagnosis. Detector changed in 5b447dd and e449904. Plain write epochs survive atomic stores and CAS outcomes get race checks. Reporting and regression validation in progress.
- #38 unresolved. The supplied witness belongs to the frozen evaluation and was not accessed. No classification of the queue crash.

### Re-check revisions

- Runtime 2552b00 and pass ce78e0c. The second #36 patch keeps the prefix itself stable. See the controls for the brpc allocator settings needed for matching individual hashes. 2,123 full regressions passed at 33d7311 before that last patch. At 2552b00, 37 focused checks, 429 window/session checks and 59 fork-replay comparisons passed. Counts overlap.
- Separate file branch bcfef0c repeated the proxy checks and all 111 completed log-roll replays. Latest 200-run means were 3.813 ms fork, 2.376 ms inproc, 4.293 ms with fresh validation enabled. See test/hybrid/rocksdb-roll.py.
- P3 already covered by 375f260 and 1aa3882. Rechecked quick, restore, matrix and timing tiers (39 timing expectations), agent-interface.py and persist.py during this round. All passed. Timing tests still depend on host scheduling.
- Independent clean-build gate and merge remain with Claude. No evaluation data accessed, no tag or freeze changed.

### State after codex stopped (Claude, 2026-12-18 evening)

- Codex stopped mid-task; Claude finished and pushed its uncommitted work. Branch tips:
  - `codexfix` 03c586d: 5b447dd **#37 detector change** (plain write epochs retained across atomic publication, CAS outcomes checked; tests atomic-ref-*.cc), 1b09077 (race reporting in model mode so pthread_once is not a scheduling point; window-demo expects bug-cutoff), 03c586d (agent guidance in AGENTS.md/SKILL.md).
  - `codex-file-proxy` f27b0ae: 9098614 (native randomized execution trials/replay on independent working trees), e449904 (#37 cherry-pick), f27b0ae (keep-helpers + the same race-reporting fix).
  - Pass `llvm21` ce78e0c (volatile scheduling points, #33).
- Verified with pass ce78e0c on both branches: regress 2133/0 (codexfix) and 2136/0 (file-proxy); fork-replay 59/0; check-quick, check-restore, check-matrix, check-timing; persist.py, agent-interface.py (needs TMPDIR=/tmp: a long TMPDIR falls back to /tmp/c11t-UID), window-demo.py. Codex's earlier fd-close-all.c failure was its environment (inherited fd).
- Untracked in wt-codexfix, for the user to decide: RESEARCH.md (paper plan), doc/file-state.md.
- #38 resolved: real catboost bug (status/review/item38/README.md). New TI-66.
- Next: Claude's gate review of codexfix ee588e9..03c586d + llvm21 2e83767..ce78e0c, and separately codex-file-proxy.

### Merged (Claude, 2026-12-18 night)

- `next` 82748b8 = codexfix (gates 64-65; gate 65 M1 fixed in 0c7c018: volatile points back off), clean build regress 2140/0, fork-replay 59/0.
- `next` 8631e5d = codex-file-proxy (gate 66; majors fixed in 37ad219, 02344b7, 3c2bf53, minors 502e65b, 0ba03ff, 93db4d5, 34f949d), regress 2204/0, fork-replay 59/0, all check tiers, persist.py, agent-interface.py.
- lib-next: libmodel next 8631e5d + libCDSPass llvm21 ce78e0c + headers (README lines 3-4).
- Branches codexfix and codex-file-proxy are fully merged; their worktrees are kept for now (wt-codexfix has untracked RESEARCH.md, user to decide).
- Next: vocabulary rename of code/API (random -> randomized execution, old names as aliases; see Claude memory/terminology), gate, then re-freeze eval/tool.lock and update eval prompts.

### Vocabulary rename merged (Claude, 2026-12-18 night)

- `next` 5b4f645 (vocab, gate 67 + fixes 6407920) and pass `llvm21` 63c0311 (vocab-pass). Old names are removed, with no aliases: randomized execution is mode `random`; `--random-sc/-mem/-bound`; scripts `mode random`; result `"mode":"random"`; session command `random N`; Python `c11t.run_random`, `RandomResult`, `c11t.random_tree`, `.run_random()`; MCP `program_random`; `randomsched.cc`/`RandomScheduler`. Scripts recorded before 5b4f645 need their mode line edited.
- Also: `-h` prints the whole usage text; an unknown command in a session file fails the run.
- Verified: regress 2208/0, fork-replay 59/0, all check tiers, hybrid scripts. lib-next = next 5b4f645 + llvm21 63c0311.
- Vocabulary rule for all project text: verification terms only (see the rename table above); no security-flavoured wording. Upstream build identifiers in scripts/clickhouse/build.sh and scripts/v8 stay.
- Next: re-freeze eval/tool.lock at next 5b4f645 + llvm21 63c0311, update eval prompts/scripts (compliance.py looks for the old API name), recalibrate rare-op mutants with #36 windows and file proxies.
