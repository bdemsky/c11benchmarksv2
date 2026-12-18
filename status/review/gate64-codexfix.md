# Gate 64: codexfix ee588e9 (delta since d43013c) and c11tester-llvm llvm21 2e83767 (delta since 28ad36f)

Date: 2026-12-18. Worktrees, kept for main:
- runtime: /home/bdemsky/mc/benchmarks/wt-gate64
- pass: /home/bdemsky/mc/benchmarks/wt-gate64-llvm, with the plugin at build/libCDSPass.so

**Verdict: do not merge yet. There are 4 majors.** Majors 1 and 2 are deterministic test regressions in the runtime. Major 3 is a semantic regression in the pass. Major 4 is a claimed fix that does not fix the pilot case.

## Test numbers

| Run | Result |
|---|---|
| `test/regress/run.sh`, new plugin | 2113 passed, 0 failed |
| `test/regress/run.sh`, old lib-next plugin | 2104 passed, 0 failed, 2 skipped (pass-wide-atomic.c, cpp20-lb.cc: features the old plugin lacks) |
| `make check-quick` (TMPDIR must be short) | pass |
| test/hybrid/*.py (self-contained) | agent-interface, choice-check, choice-dfs, codex-review, e2e-agent, mcp-client, model-results, private-fds, restore-switch, scene-store, store-verdicts and twice pass. **persist.py FAILS** (major 1). c11session, describe-sync, names-stable, scene-rates, trace-check and window-demo need a program argument, so they were not run. |
| fork-replay.sh | **58 passed, 1 failed**: session-pick-races.c (major 2) |
| GenMC sample (saver/*, synthetic big0 and weak-cas-loop, data-structures buf_ring, ticketlock, mcs_spinlock, linuxrwlocks, ttaslock, twalock, seqlock), new plugin | OK 62, OK* 1, DIFF 1, FAIL 1, SKIP 2 |
| Same sample, old plugin | OK 62, DIFF 2, FAIL 1, SKIP 2 |

The two plugins differ only on two fixtures, and both differences come from 114f1a2's new strict-CAS default:
- saver/spin-cas5: 2 with the old plugin (DIFF), 3 with the new (OK, fixed).
- saver/spin-cas2: 42 with the old plugin, **696** with the new (OK*: GenMC also gives 696 without spin-assume, but 42 with it). This is a 16x blow-up on the direct `while(!CAS)` shape. It is expected from the design, but note it.

The remaining differences are the same with both plugins. spin-load is a DIFF and loop-undef fails to compile.

## Majors

### 1. persist.py `test_stop_all_and_sigterm` leaks the busy session's dir, and the leak cascades to every later test

The failure is deterministic: 3 of 3 runs on the branch fail, and 0 of 3 on base d43013c, built from the same tree.

The leaked dir belongs to s1, the session stopped by `stop_all()` while its `async explore` runs. It holds s0, s1 and w1-1 … w1-184.scr, and w1-184.scr is empty. Something now leaves the window scripts' dir behind when the engine is stopped mid-explore. Candidates:
- the dir now lives under TMPDIR;
- the new engine_seq or reply_seq shutdown path;
- the result_write / end_choices reorder.

I did not isolate the cause.

Repro:
```
mkdir -p /tmp/claude-1000/g64; cd wt-gate64
TMPDIR=/tmp/claude-1000/g64 CDSPASS=<plugin> C11=$PWD PYTHONPATH=$PWD/python python3 test/hybrid/persist.py -k test_stop_all_and_sigterm
# FAIL test_stop_all_and_sigterm: files left: ['/tmp/claude-1000/g64/c11tester-session-XXXX']
```
In the full run, the same dir then fails 11 or more later tests.

### 2. fork-replay.sh `session-pick-races.c` transcripts differ

This is also deterministic: 3 of 3 on the branch fail, and 2 of 2 on base pass.

In replay mode, the lines "script sd-…/s3.scr diverged at step 6 … / script failed" print two lines later than in fork mode. The transcripts differ only in this ordering. That breaks the fork-vs-replay oracle. A likely cause is the new output timing in finish_execution:
- `result_write` moved after `end_choices`;
- the new `print_execution` condition for the first nonzero program exit;
- or the script's failure exit, which now counts toward `nonzero_exits`.

Repro: `TMPDIR=<short> CDSPASS=<plugin> bash test/hybrid/fork-replay.sh test/regress/session-pick-races.c`

### 3. Pass 48de80c: plain volatile is no longer modeled as atomic, so volatile spin-waits hang silently under randomized execution and -g

The default now leaves non-atomic volatile accesses native and gives them only race hooks. A thread that spins on a volatile flag therefore never yields to the scheduler, and the run hangs with no diagnostic. With lib-next's plugin, the same program completes 10 of 10 executions.

The change follows C11, and README documents `-cds-volatile-atomics` as the escape hatch. The problems are these:
- volatile-flag synchronization is a common legacy idiom;
- the outcome is a silent wall-clock hang rather than a race report;
- -g never ends;
- neither agent-guide nor the runtime warns about it.

This is a behaviour regression for agents. Possible fixes:
- make a native volatile load a scheduling point, or a livelock or race-diagnosable event;
- or keep the legacy default until the runtime can report it.

Repro (scratch/vol/vspin.c):
```c
volatile int flag; int data;
void *t(void *a){ data=42; flag=1; return 0; }
int main(){ pthread_t th; pthread_create(&th,0,t,0); while(!flag); pthread_join(th,0); }
```
Build it with the new plugin. `C11TESTER=-x10` and `C11TESTER=-g` both hang past 30 s, with no output after the seed line. The old plugin prints "10 complete".

Among the GenMC correct tests, only buf_ring has volatile fields, and its count is unchanged (1218).

### 4. Fixlist #8 is not fixed for the pilot case (S05)

`spin_cycle()` recognizes only test-and-set locks: a 0→1 RMW owner, and waiters whose last CAS read 1. S05's queue spin lock deadlock is a lock-order inversion. It is still reported as a livelock, 1039 times in 2000 runs:

`Livelock suspected: possible starvation or spin wait (no progress in 65536 actions, 2 repeated values)`

The new wording, "possible starvation", now invites an agent to dismiss a real deadlock as a random tester artefact. That is a wrong claim to agents. The fix should either:
- generalize the cycle detection to "each spinning thread waits on a location that only another spinning thread can change";
- or keep the definite livelock wording unless starvation is actually plausible, for example when some runnable thread is not spinning.

Repro: build S05 as in its Makefile against wt-gate64, then run `C11TESTER='-x2000 --seed=1' ./S05`.

Under -g, S05 still reports no bug. It does print the new line "TruSt coverage: not exhaustive (event bound reached) … Try randomized execution", which meets #9's minimum.

## Fixlist check (items 1–30)

Verified working, on the pilot subjects S01, S05, S06 and S10 or by the tests:
- 1. The repr shows the verdict and race counts. Verdicts seen: `racy` on S06 and `buggy` on S05.
- 2. Witnesses appear per bug and for the first race, with attempt, seed, epoch and script. They replay with a matching trace hash, in randomized execution, -g and -G (S01, S06).
- 3. Races are structured records with site and function, for example `ledger.cc:66:28 move(int,int,long)`.
- 4. `r['verdict']` works.
- 5. A bug or race exits 1, as in S05 and S06, and -g with no bug exits 0. `--legacy-exit` restores the old behaviour.
- 6. Passing a replay script to `--session-file` fails and names `--replay`.
- 7. TMPDIR is honoured.
- 10. The summary says "Randomized execution complete".
- 11. The coverage line is printed.
- 12. `first_execution` follows `num_total`, and `attempt` is separate.
- 13–16. The docs were added. The -W/-w text was checked against the help.
- 17. The -M/-W text is now separated in the help.
- 20. asm-note-first passes.
- 21. EBADF on internal fds, plus reply_seq and engine_seq. private-fds passes.
- 22. inproc compares affinity, sched_attr and personality at rewind. inproc-task passes.
- 23. UTF-8 is handled.
- 24. All bugs are returned (up to 16), plus `bugs_more`.
- 25. Paths are escaped.
- 26. MCP cancellation works. mcp-client passes.
- 29. pass-spin-cas-retry passes with both plugins.

Partial:
- 8 (major 4 above).
- 9 is met at the minimum: -g still misses S05, but now says it is not exhaustive.

Not exercised beyond the suite: 19 and 28 (the flaky tests passed in both full runs) and 30 (doc only).

## Pass review notes (48de80c, accbce8, 114f1a2, merge 2e83767)

- CAS failure acquire in `shouldInstrumentBeforeAtomics` is correct.
- accbce8 is opt-in, and its reorder is a legal compiler transformation (a superset of behaviours). Fine.
- 114f1a2:
  - A loop-invariant bound dominates the load: SSA plus the latch compare guarantee it.
  - `preserveCasRetry` is restricted to one-block strong CAS loops.
  - No modeled atomic is dropped.
  - The only -g count change in the sample is the spin-cas2/spin-cas5 shift above.
- The merge is clean, with no conflict hunks.

## Minors (one line each)

- `--record-findings` turns on the per-execution "execution N hash" line. Python captures all of it: 20k runs give 20k lines.
- `c11t.run_random` leaves a `c11-witness-*` dir in TMPDIR for every run with findings, and nothing cleans them up. One hybrid pass left 21 (/tmp inode concern).
- `check-quick` and Session fail opaquely when TMPDIR is long, with "AF_UNIX path too long". test-tiers.md should say to use a short TMPDIR.
- `ModelAction::history_location()` dereferences `reads_from` for any `is_read()`. A pending read stores its size in that union, so this is safe only if no pending read reaches `sc_add_trace`. Add an assert or check.
- spin_cycle only recognizes 0/1 lock values, so any lock word that is not 0/1 falls back to the livelock message.
- spin-cas2 is now 696, versus GenMC's 42 with spin-assume. Document this in genmc-mode.md as a deliberate strict-CAS default.
- `RandomResult.verdict` is None, not "nonzero-exit", when the program exits nonzero with no bug. The docs do say "missing = inconclusive".
