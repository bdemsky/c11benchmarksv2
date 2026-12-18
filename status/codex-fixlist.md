# Fix list for codex (from the bugfind pilot, 2026-12-18)

Scope: concurrency bugs in ordinary programs. Programs that deliberately interfere with the tool are out of scope; accidental interference from buggy programs is in scope.

These are tool and interface fixes only. Don't build test corpora or run evaluations; Claude does those (see HANDOFF.md).

Branch: `codexfix`. Add a regress or hybrid test for each fix.

## Results and witnesses (highest priority)

1. **Races are invisible in `RandomResult`.** Its repr omits `race_executions`, so `buggy=0` looks clean. Show race counts in the repr, and add a top-level `verdict` field (clean, buggy, racy) that counts races as findings.
2. **No witness per bug from one-shot randomized execution.** For each bug group, record and expose the first failing execution number, the seed or epoch, and a saved replay script path, in the result file, `RandomResult` and MCP. Agents had to re-run the binary by hand to get a witness.
3. **Race reports are raw PIE offsets.** Symbolize them (file:line:function), and expose races as structured records (access pairs, threads, source locations) in the result file, `RandomResult` and MCP, not only as text in `.output`.
4. **`RandomResult` isn't subscriptable**, though the guide names its fields as if it were. Make it subscriptable, or fix the docs, so field access matches what the guide shows.
5. **Exit status is 0 when bugs are found.** Return a nonzero status (documented) when a run finds a bug or a race. A flag can restore the old behaviour if needed.

## Silent failures and environment

6. **`--session-file` given a replay script** prints "unknown command" per line and carries on. Fail, and suggest `--replay`.
7. **Session scripts ignore TMPDIR** and land in `/tmp/c11tester-session-*`. Honour TMPDIR, or a `--session-dir` default, everywhere. /tmp here is a small-inode tmpfs.

## Reporting accuracy

8. **Spin-lock deadlocks are reported as Livelock.** When the threads are all spinning on values that only another spinning thread can change, report the cyclic wait as a deadlock, with the wait-for cycle. Also mark spin-wait starvation livelocks under the random tester as possible scheduler starvation rather than definite hangs.
9. **`-g` misses the spin-lock lock-order deadlock.** It reports incomplete, with an `event_bound` loss and no bug, but randomized execution finds it. At minimum, an `event_bound` loss must make the summary say "not exhaustive; may hide bugs (spin/livelock)" and point to randomly explore. Ideally, `-g` should detect it.
10. **The randomized mode summary prints "Model-checking complete".** Use mode-correct wording.
11. **The `-G`/`-g` summary has no explicit coverage line.** Print `exhaustive: yes/no (reason)`, as windows now do.
12. **`-g` `first_execution` counts pruned executions**, so it can be larger than the reported execution total. Report a number consistent with the totals, or label it clearly.

## Docs and help

13. **Whole-program checking is buried.** Put "whole program, exhaustive: `-g` (stop at first bug) / `-G` (explore past bugs)" in the quick start of AGENTS.md, SKILL.md and agent-guide.md, next to one-shot randomized execution.
14. **Explain blocked, pruned, loss and bound** in the agent guide, not only in genmc-mode.md.
15. **Show the replay workflow (`--replay`) in the quick start.**
16. **State whether `-g` explores spurious weak-CAS failures** (and how `-w` relates to it).
17. **Help formatting:** `-h` runs the `-M` and `-w` text together.

## Carried over (from HANDOFF.md)

18. Gate review and merge of `codexfix` and `wide-atomic`.
19. Flaky tests: `window-lazy-forgot.c`, `stop-run-reaped.c`.
20. `cds_asm_note` doesn't create the model first, so an asm in main before any other hook is missed.

## From the interface audit (status/review/audit-2026-12-18-iface.md; repros in status/review/audit-iface-repros/)

21. **(minor; was major) A program's writes can reach libmodel's internal fds.** The read/write/writev wrappers don't block them. Scope is ordinary programs, so forging a convincing reply is out of scope. What stays relevant is an accidental stale-fd write (a use-after-close bug) that desyncs the session, plus fidelity: natively that fd would not exist. Fix: return EBADF for internal fds in the I/O wrappers, as the program would see natively, and add reply sequence numbers so a desync fails loudly.
22. **(major) inproc doesn't rewind affinity, nice, scheduler policy or personality.** This leaks state into the next execution and yields false bugs or replay loss. Fix: mark the worker dirty for these calls (including via `syscall()`), or save and restore them.
23. **A result file with a non-ASCII bug message turns malformed.** The bug message is cut mid-UTF-8 at 159 bytes and escaped raw, so all counts are lost.
24. **MCP `program_random` returns at most 10 bugs** with no remainder count.
25. **A space in TMPDIR breaks `c11t.run_random` and one-shot Session**, which then report a misleading no-checker-result.
26. **MCP ignores `notifications/cancelled`.**
27. **agent-guide.md:121 quick start crashes** when `conflicts` is None.
28. **Flaky test `stop-run-grace.c`** (timing-dependent).

## From the core audit (status/review/audit-2026-12-18-core.md): no major issues

29. **`pass-spin-cas-retry.c` fails with lib-next's plugin.** Commit 2f8a3b4 dropped `-mllvm -cds-strict-cas-retry` from its CFLAGS. Restore the option, or add a REQUIRES-PASS line.
30. **(investigate; predates the branch) qspinlock N=2:** C11Tester reports a write/write race that GenMC does not. Find out which tool is right.

## Gate 64 (status/review/gate64-codexfix.md): blockers for merging codexfix and llvm21

31. **(major) `test/hybrid/persist.py` `test_stop_all_and_sigterm` leaves the stopped session's dir behind.** Every later test then fails. Fails 3/3 on the branch, passes on d43013c.
32. **(major) `fork-replay.sh` fails on `session-pick-races.c`.** The divergence lines print 2 lines later in replay mode. Likely the end-of-execution output order in model.cc.
33. **(major, pass 48de80c) Plain `volatile` is no longer modelled as atomic by default**, so a spin on a volatile flag hangs silently in randomized execution and -g. Repro: gate64-repros/vspin.c. Decide the policy with the user. Under C++20 it is a data race and should be reported as one, not hang.
34. **(major) #8 is not fixed for pilot S05.** The spin-deadlock check only recognises test-and-set (0→1) locks; S05's queue-lock (MCS) inversion is still "Livelock suspected: possible starvation", wording that invites dismissing a real deadlock. Detect the cycle generally: each spinning thread waits on a location that only another spinning thread will write. Or at least don't call it starvation when every runnable thread spins.
35. Minors:
    - `--record-findings` prints a line per execution;
    - `c11-witness-*` dirs leak in TMPDIR;
    - test-tiers.md should say to use a short TMPDIR;
    - assert in `history_location()` for pending reads;
    - document spin-cas2 696 in genmc-mode.md;
    - `verdict` should be distinct when the program exits nonzero with no bug.

## Windows on real programs (from building the eval corpus; eval/benchmarks/*/mutants/*.yaml `rare_op` sections). Top priority for the thesis.

36. **(major) Windows around rare operations fail on real benchmarks.**
    - **catboost chunk switch**, `--window-at=queue.h:314 -b 3000`: 0 complete, 284 pruned, 16 blocked.
    - **catboost**, `--window-at=queue.h:286`: window executions run for hundreds of seconds, because a consumer spins on yield.
    - **brpc ExecutionQueue join**, `--window-at=execution_queue.cpp:268`: every execution is pruned with "read with no feasible write at futex wait". Windows can't get past bthread's raw-futex butex.

    Needed:
    - raw futex wait/wake inside windows;
    - bounded spinning (spin-assume or yield handling) inside windows;
    - pruning that explains itself (why each execution was pruned);
    - a documented recipe for `--window-threads` and `--window-ends` on real programs.

    The thesis (box a rare operation and model-check it) depends on this. Repro builds: `eval/scripts/build_mutant.py` for catboost m10/m11 and brpc m09/m10.
37. **(investigate) A possible missed race:** a plain constructor write racing an `atomic_ref` load seems not to be reported (catboost m06/m10/m11 never detected).
38. **(resolved by Claude: real C++20 bug in catboost TLockFreeQueue reclamation, not a tool artifact; see status/review/item38/README.md.)** Follow-up for the tool: TI-66 (report use-after-free at the load; replay drifts through freed memory because of the glibc tcache key).
