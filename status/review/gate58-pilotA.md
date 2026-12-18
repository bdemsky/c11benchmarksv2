# Gate 58: pilot-fixes (next..pilot-fixes, 5 commits)

**Verdict: no majors. Mergeable.**

## Test runs
These ran on the worktree's libmodel.so, which was up to date with the last commit. The plugin was CDSPASS=lib-next.
- test/regress/run.sh: 1869 passed, 0 failed.
- test/hybrid/fork-replay.sh: 58 passed.
- test/hybrid/persist.py: all tests pass, test_cancel_progress included.
  - With TMPDIR set to the deep scratchpad path, test_scripts_cap, test_client_errors and test_scripts_cap_dfs failed with "AF_UNIX path too long". That comes from the environment: rerun with a short TMPDIR, all three pass.

## Checks for majors (none found)
- **(4) The word shared with qwoken.** An action is never both kinds:
  - site_pc is only set by the cmodelint hooks, on actions whose qop is Q_NONE.
  - qwoken is only written for futex actions that sysfutex.cc creates (add_qwoken runs under Q_WAKE/Q_MOVE).
  - Every reader of qwoke or qwoken_beyond checks for Q_WAKE/Q_MOVE first.
  - execution.cc's set_qop(Q_NONE, ...) leaves the word alone.
- **(4) The frame walk.**
  - It stops after 8 frames, and the frame pointer must strictly increase, by at most 1 MiB, stay 8-aligned and stay below top. So it cannot loop.
  - For a program thread, top is its thread pointer (real pthreads with default attributes, so [fp, tp) is mapped stack). For main, top is __libc_stack_end. Reads stay in mapped stack.
  - See m1 for the remaining edge case.
- **(4) Allocations and determinism.**
  - The cache and the line arena are MAP_SHARED mappings made in func_site_callers_enable. Every call site runs at init, before the snapshot: session_init, conflicts_parse, window init and scene parse. In a session the scene parse call is a no-op, because session_init already enabled it.
  - No program-heap allocation happens during an execution.
  - site_pc is not used in trace hashes or scripts. It only feeds conflict keys, which are written out as FILE:LINE, and at= matching.
  - Test with an -O0 std::atomic + shared_ptr program, `-x 300 --conflicts -s 7`, run twice: the conflict files are byte-identical. Sites are named p0.cc:6/7 with functions w/r. Time and RSS are the same as lib-next (1.25 s, 41 MB).
- **(3) Cancel is exhaustive overall.** Test: msqueue, run_until msqueue.c:35, window events=12.
  - A full explore ran 8579 executions.
  - Async explore, cancelled after 1, 3 and 7 executions, then explore until exhausted: 10+8569, 9+8570, 8+8571. Every split sums to 8579, and the final complete/blocked/pruned/groups counts match the full run.
  - The cancelled reply has cancelled=true and exhausted=false.
  - Cancel goes through the same stop path as a budget stop, so the continuation state is the budget stop's.
- **(3) TI-50.** TI-50 is in next, but it leaves sessions unchanged, so it does not interact with cancel.
- **(1) False positives.** A program built with the plugin but without -cds-func-events has no cds_func_enter relocation; only cds_func_entry/exit show up. libmodel's own reference to cds_func_enter is a defined symbol, which the SHN_UNDEF test skips. No false positive.

## Minors
- m1: An out-of-line header function without frame pointers (-O2, e.g. shared_ptr's _M_release) leaves a garbage rbp for the walk.
  - On a normal stack the walk stays in mapped memory, so the cost is at worst a wrong attribution.
  - On a sigaltstack below __libc_stack_end, top becomes main's stack end, so the walk could read up to 1 MiB above the alternate stack into unmapped memory and fault. Contrived; not reproduced.
- m2: ra_kind's cache insert writes kind and then ra without atomics. Processes running at the same time could pair an address with the wrong kind (only if executions ever run concurrently).
- m3: The server reads the progress page's fields one at a time, so status can briefly show ran and the outcome counts out of step.
- m4: `cancel` while a job other than explore or randomized runs (e.g. run_until) replies cancelling:true but has no effect. The flag stays set until the next start_job resets it.
- m5: fe_binary_scan runs once, at model ready, so a library built with function events and dlopen'd later is not seen (TI-53 can still happen there).
- m6: Distinct header calls on one line merge into one site, e.g. the shared_ptr copy and c.load() at p0.cc:7. This matches how line keys already work; noted only.
