# Minors backlog triage (big final review), next b61bcc2

Input: status/minors-backlog.md and the gate reports in status/review/ (gates 9 to 42).
Target: next b61bcc2 (wt-next, read only), lib-next/libmodel.so and libCDSPass.so (the same build; pass c11tester-llvm e0dc773).
Method: read the code at b61bcc2 and `git log 066b21f..b61bcc2` (the fix commits list the minors they closed). Where an item
names a reproducer, I ran a small one built against lib-next (scratch `scratchpad/minors/`, now deleted).

Status: **FIXED** (by a later change), **PRESENT**, **OBSOLETE** (the code or encoding is gone), **UNKNOWN** (could not tell cheaply).
Class (for PRESENT only): **MAJOR** (promoted), **FIX** (cheap, worth it), **DOC** (won't fix, document it), **PERF** (perf backlog).
Effort: hours for one agent, including a regress test where one makes sense.

## Summary

Rows: 227. There is one row per backlog line. Each "N minors in the report" line is split into one row per report
minor that the gate's fix commit did not close. The minors a fix commit closed are grouped into one FIXED row per gate,
so the FIXED count undercounts the closed minors (19 grouped rows hold 2 to 15 minors each).

| Status | Rows |
|---|---|
| FIXED | 44 (19 of them grouped) |
| PRESENT | 131 |
| OBSOLETE | 3 |
| UNKNOWN | 49 |

| Class (of PRESENT) | Rows |
|---|---|
| MAJOR (promoted) | 4 |
| FIX | 55 |
| DOC | 56 |
| PERF | 16 |

UNKNOWN is large because most of the agent-API UX minors (gates 21-28) were not re-run one by one. None of them was a
verdict risk in its gate report, except rows 50 and 103 (see the plan).

**Promoted to major (1-3 reproduced on lib-next; 4 found by reading the code):**
1. **g15-C: a window with `at=` stops reports a deadlock among the other threads as `complete`, and the claim is
   "exhaustive".** `model.cc:1225` counts any execution in which a thread hit a stop as complete before the
   assume-blocked and deadlock checks. Repro `dlx.c` (t0 stores at line 5; t1/t2 ABBA on two mutexes): `step 1; window
   at=dlx.c:5; explore` gives complete 7, buggy 0, `"bugs":[]`, "exhaustive ... with stops"; the same window without
   `at=` gives the deadlock. This is a missed bug under an exhaustive claim. The gate 15 report called it a constraint.
2. **g37-m3: `sem_getvalue` and a failed `sem_trywait` are seq_cst chain RMWs (`sysfutex.cc:570`), so they synchronize
   with `sem_post`.** glibc reads the count relaxed, and POSIX lists neither as synchronizing. Repro `sg.c` (T1: `d=1;
   sem_post`; T2: `sem_getvalue`, then reads `d` if the value is 1): `-g` gives 2 complete and no race; 200 randomized execution
   executions give no race (the failed-trywait case is by reading). The data race is real, and it is missed in every execution, not only in one order as the
   gate said.
3. **g11c-C5: a bad option prints the usage and exits 0 without running the program.** Repro: `C11TESTER=--bogus` and
   `--script-exit=0` both give rc 0 and no executions. A harness or agent that reads "rc 0, no [BUG]" gets
   a false pass from a typo. `print_usage` ends with `exit(EXIT_SUCCESS)` (`main.cc:318`) on every error path.
4. **g28-m7: `Store.program()` falls back to `program_abs` without saying so** (`storage.py:216`). A copied or moved store
   whose relative program is missing (a fresh worktree before the build, a CI checkout) silently checks the original
   tree's binary, and `map check`/`regress` give verdicts for the wrong build.

## Table

Gate ids: gN-mK is minor K of gate N's report; g11c-CK is gate 11c's minor CK; "auth" is a step author's list.

### Gates 9-13

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 1 | `spuriousCount()` scans the whole graph on every weak-CAS push | g9-M1 | PRESENT | PERF | trust.cc:1923 loops over `f->graph` | a running count in TFrame, restored with the frame | 1 |
| 2 | auxv walkers see an empty auxv after the guard is removed (double NULL) | g10b-A | FIXED | — | e467b5f (minors-b): the slot stays as _C11T=___; env-guard.c | keep the slot as a short dummy entry (`_C11T=`) instead of shifting; fixes 2 and 3 | 0.5 |
| 3 | the zeroed guard shows as ~30 empty entries in /proc/self/environ | g10b-B | FIXED | — | e467b5f (minors-b): with 2 | with 2 | (in 2) |
| 4 | over 65534 env vars silently truncated | g10b-C | FIXED | — | main.cc:1235-1241 skip the re-exec with a warning | — | — |
| 5 | trace-hash key of argv/env strings changes when a variable is inserted before it | g10b-D | FIXED | — | 89fb3d2 (minors-d): documented, scripts.md trace-hash keys | scripts.md 3.2.1: "(the string's index in argv/envp, offset): a variable inserted before it changes the hash" | 0.1 |
| 6 | `--seed 0x0x5` accepted | g10b-E | FIXED | — | parse_u64 rejects it (gate 12 §3) | — | — |
| 7 | shadow memory 8 B per byte for huge memops; >62 threads expand records | g12 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 8 | gate 12 triage: snapshot_calloc NULL, compare.py cap, recordCalloc dead, commit-message nit | g12 | FIXED | — | mymemory.cc:78 OOM_CHECK; TI-15 fixed; recordCalloc gone; the nit is in history (obsolete) | — | — |
| 9 | TI-14, TI-16, TI-17, TI-20 | TI | FIXED | — | tool-issues.md: TI-14 9526322, TI-16 0e886a1, TI-17 not reproduced, TI-20 77abe03 (--wrap) | — | — |
| 10 | TI-20 remainder: libstdc++ and libgcc_s can reach the program's mem*/str* | g11/TI-20 | FIXED | — | 0b6ba37 (minors-b): README line | README: "libmodel patches libgcc_s's GOT; a program-defined memcpy is still seen by libstdc++ code that libmodel calls" | 0.1 |
| 11 | `expect-outcome buggy` accepts any bug | g11c-C3 | FIXED | — | 9761aa7 (minors-d): `expect-bug TEXT|FILE:LINE`; the buggy line names the bug; script-expect-bug.c | `expect-bug TEXT` (substring of the message, or FILE:LINE), written by the recorder from the bug; print which bug fired | 2 |
| 12 | relative --record/--replay resolved at model start, not process start | g11c-C4 | FIXED | — | 6a70861 (minors-d): paths resolved against the cwd saved at startup (model_startup_path); script-paths.c | take the cwd in libmodel's constructor (record_startup_strings) | 0.5 |
| 13 | bad option value prints usage and exits 0 | g11c-C5 | FIXED | — | 7178a15 (minors-b): EXIT_FAILURE on every option error (-h alone 0); bad-options.c | `print_usage(params, status)`: EXIT_FAILURE on errors, 0 only for -h | 0.5 |
| 14 | parser leftovers (`-w -5`, extra tokens, `--seed` shown as -s, `@dir/f.c:N`, 0-byte script rc 0) | g11c-C6 | FIXED | — | 7178a15 (minors-b): opt_number, extra words refused, long names; e3861c0: 0-byte script refused; script-checks.c parser 3. `@dir/f.c:N` not changed (script.cc, batch D) | one checked number parser (no sign, no trailing junk); refuse extra tokens; long names in messages | 1 |
| 15 | script path over 1024 bytes truncated; getcwd failure silent | g11c-C7 | FIXED | — | 6a70861 (minors-d): RECORDER_PATH 4096; over-long path or getcwd failure refused (exit 1, ENAMETOOLONG); script-paths.c | refuse (error) on truncation or getcwd failure | 0.5 |
| 16 | parent-side append can duplicate a chunk / touch an inconsistent mspace | g11c-C8 | FIXED | — | 1fa0328, e87cc18 (minors-d): flushBase/flushDone, a died-mid-flush execution is truncated, not duplicated; script-flush-die.c. Left: abandon still allocates (addf) in a possibly inconsistent mspace | re-check in the scale-spill gate (clear before write; length field) | — |
| 17 | message consistency (rmw vs cas-read; "ok" after "failed"; cas-fail text) | g11c-C9 | FIXED | — | 90a024a (minors-b): "script execution: <outcome> (the script failed: N failures above)", cas-read/rmw-read in diverge text; script-takeover.c, script-end-stop.c | print "script execution: complete (the script failed: N reasons)"; use the comment's type names in diverge text | 0.5 |
| 18 | `end stop` runs one more action after a divergence | g11c-C10 | FIXED | — | 94f48b1 (minors-b): stops before the next action; script-end-stop.c | stop before the next action is chosen (check `st->stop` in the scheduler before picking) | 1 |
| 19 | recording a replay that stopped early writes `end random` | g11c-C11 | FIXED | — | 9761aa7 (minors-d): `end stop` recorded when the replay stopped; script-end-stop.c | record `end stop` when the script stopped the execution | 0.5 |
| 20 | doc/UX (a)-(j): -g `finish` claim, `val:0` initial value, heuristics, `@prog.c`, hex lines, no line when `end random` takes over, `--exec` note, buggy exit code, "must be impossible", misc | g11c | FIXED | — | (a)(b)(c)(h)(i) 89fb3d2 docs; (d)(e) 9761aa7 `@file:line` checks; (g) a28aad2 --exec override note; (f) minors-b; (j) partly obsolete (C10 fixed, hash line printed) | one scripts.md pass for (a)-(e), (h)-(j); print the takeover line at -v0 (f); `--exec` note (g) | 1.5 |
| 21 | lock locations in script comments are raw addresses | g11 | FIXED | — | 8d6bfe0 (minors-d): one addr_name (heap site, tj_done[cid], symbol+off, address) in comments and trace; script-names.c, script-names2.c | name locations as race_id does (symbol+off, heap site) in comments | 1 |
| 22 | on_exit handlers and thread_local dtors don't run at a thread's exit() | g13-1 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 23 | -g: a thread's exit after main returned runs pre-model static dtors | g13-2 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 24 | two concurrent exits: single static `exit_status` | g13-3 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 25 | exit status not masked with & 0xff | g13-4 | FIXED | — | 4ecdf06 (minors-b): masked where kept; exit-status-mask.c | print `status & 0xff` | 0.1 |
| 26 | quick_exit from a thread ends the run silently, rc 0 | g13-5 | FIXED | — | 6925735: quick_exit/_exit end the execution like exit (threads.cc model_thread_exit_now) | — | — |
| 27 | -g executions bounded after an exit count as complete | g13-6 | FIXED | — | ab6858b (minors-a): cut off before exit is blocked; exit-after-cutoff.c | — | — |
| 28 | fd visibility (close of runtime fd returns 0, /proc/self/fd, F_DUPFD, RLIMIT lowered) | g13-7 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 29 | RLIMIT_NOFILE < 64 uses the old placement, undocumented | g13-8 | FIXED | — | 4af9a7c (minors-a): documented | — | — |

### Gates 14-18 (windows, sessions, SC, fork, await)

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 30 | `--window 0` refused when main's first op is a primitive | g14-1 | FIXED | — | repro: mutex-first and barrier-first programs open at step 0 with -g's complete/blocked counts | — | — |
| 31 | `--window-at` can't match pthread_create/join lines | g14-2 | FIXED | — | b5006f2 (minors-a), 265a26c: --window-at and at= stops use the pthread call's line; window-at-pthread.c | — | — |
| 32 | refusal "reads from a write that is not in the prefix" is cryptic | g14-3 | FIXED | — | 1890e9a (minors-d): refusal names the likely cause (unadoptable_why); window-lazy-forgot.c | name the likely cause (mixed-width or unrecorded write) | 0.25 |
| 33 | `-W` counts the prefix's spurious CAS failures | g14-4 | FIXED | — | 8bc344b (minors-a): window summary and session claim note the prefix's -W use; window-weak-budget.c | — | — |
| 34 | window session at `--window 0` ~15% slower than -g | g14-5 | PRESENT | PERF | not re-measured | perf backlog | — |
| 35 | call_once/pthread_once before main's first model action runs natively | g14-6 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 36 | eff_writes keeps counting past -b | g14-7 | UNKNOWN | — | trust.cc:2019 reads it; not re-checked | check with a -b window test | 0.25 |
| 37 | uninit-barrier: `--window 0` differs from -g | g14 | FIXED | — | repro (barrier-first): complete 2, blocked 2 in both; the window also has 2 pruned | — | — |
| 38 | gate 15 fixed minors: session dir removed, at= on inlined call sites, expect OOB, committed .pyc, blocked-spin doc | g15-1,2,3,11,12 | FIXED | — | 7542943; script.cc:1004 matches any chain position; session.md:1396 | — | — |
| 39 | `pick 1 rf=9.9` on a step with no read accepted | g15-4 | NOT REPRODUCIBLE | — | e510483 (minors-c): every step's annotations are checked; pinned by session-pick-races.c | — | — |
| 40 | `random N`/`explore N` cast long long to int | g15-5 | FIXED | — | e510483 (minors-c): numbers parsed in int range (64-bit for addresses); session-pick-races.c | — | — |
| 41 | replay/record log absolute paths into the temp session dir | g15-6 | UNKNOWN | — | not re-checked | session.md note | 0.1 |
| 42 | program arguments not saved in the session file | g15-7 | UNKNOWN | — | not re-checked | session.md note or an `args` line | 0.25 |
| 43 | `--session-file`: a failed command without expect not counted | g15-8 | UNKNOWN | — | not re-checked | count `ok:false` as a failure | 0.25 |
| 44 | a disconnect is noticed only at the next reply | g15-9 | FIXED | — | e905c83: nest_wait polls the socket for POLLRDHUP while executions run | — | — |
| 45 | c11session close() leaks the socket; kill() kills only the top process | g15-10 | FIXED | — | 15a2e00/2a25cb5: c11t package, process groups, reaper | — | — |
| 46 | step 4 limitations: no final memory values in outcomes; near-unique groups; line 0 at -O1; one driver per window in the heap | g15-auth | PRESENT | DOC | design limits | session.md limits list | 0.25 |
| 47 | window with stops: an execution where some thread hit a stop counts as complete before the deadlock checks | g15-C | FIXED | — | 9b5c724 (minors-a): stops windows: deadlock/stall checks before complete; session-stops-deadlock.c, session-stops-stall.c (seeds pinned 932e471) | — | — |
| 48 | sc_certified true when the execution order is not a psc linearization | g16-1 | FIXED | — | 1890e9a, 4269408 (minors-d): adoption refuses a prefix with an unordered pair that both orders make backward; otherwise, only when lazy mo left an SC-relevant pair unordered, the validator's check (cap 2000 events, 64 steps, 64 MB; over it the claim notes "not checked"); window-psc-linearization.c, window-psc-cap*.c, window-psc-scale.c | uncertify at adoption when the window's prefix fails the validator's linearization check (as gate 40 M1 did for TI-27) | 2 |
| 49 | `--window-no-cut` fails on g147_CO/g273_CO; doc says no-cut equals -g | g16-3 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 50 | sc-free path: a forced priorset can drop coherence edges | g16-4 | NOT REPRODUCIBLE | — | minors-a: instrumented ok&&!coh in process_read: 0 hits over full regress (1532), window-scripts.sh, window-oracle.py (204 windows); C11-rules edges include the C11-off ones given sb coherence edges | — | — |
| 51 | `--random-sc=c11` not written to a script's options line | g16-5 | FIXED | — | 6f11631 (minors-b): recorded, applied, session header too; script-checks.c parser 3 | add it (and accept it in the options line) | 0.25 |
| 52 | docs: losses from S contradicting porf, not hb; genmc-mode.md overstates | g16-6 | UNKNOWN | — | not re-checked | doc pass | 0.25 |
| 53 | constraint: S = execution order loses RC11-allowed outcomes (iriw_lost) | g16-C1 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 54 | nesting depth > 1 unreachable; NEST_MAX/multi-level code untested | g17-2 | PRESENT | FIX | snapshot.cc:433 NEST_MAX 3 | drop to depth 1, or a synthetic nest test | 1 |
| 55 | W killed: message names a child's script; window .scr files land in the cwd | g17-1 | FIXED | — | 9e82034 (minors-d): message names W's own script; .scr location kept in the cwd and documented (89fb3d2); window-parent-killed.c | put window scripts in the session/record dir; name W's own script | 0.5 |
| 56 | OUT_LEVELS and NEST_MAX should be one constant | g17-3 | FIXED | — | 6e105fe (minors-b): SNAPSHOT_NEST_MAX/KEEP_LEVEL/LEVELS in snapshot.h | one constant | 0.1 |
| 57 | raise(SIGSEGV) prints si_uid/si_pid as the fault address | g17-4 | FIXED | — | 0abdf98 (minors-b): address only for si_code > 0; raise-segv.c | print the address only when `si_code > 0` | 0.1 |
| 58 | docs: name --window-replay as the workaround | g17-5 | OBSOLETE | — | M1/M2 fixed in 5fa41c4; windows.md:38,91 describe --window-replay | — | — |
| 59 | stale ulimit pre-check | g17-6 | FIXED | — | 3d53b61 checks reservations | — | — |
| 60 | constraints: raw clone doesn't carry robust futex lists, timers, pending signals; long prefixes need C11TESTER_HEAP_MB | g17-C | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 61 | per-child cost linear in the prefix; continue/restore/replay still replay | g17-auth | PRESENT | PERF | the cost part is fixed (20f487d linear adoption and reused check, 9f9055b lazy adoption); continue/restore still replay | perf backlog (fork for continue) | — |
| 62 | in-window grant repeats executions (7 complete, 2 distinct) | g18-m1 | UNKNOWN | — | no fix in the log; not re-run (needs gate 18's m2-tryrd prefix) | dedupe the granted re-iteration, or count it redundant | 1 |
| 63 | plain stores/memset to a primitive word don't wake parked waiters | g18-m3/m4 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 64 | adoption sets ctid from the runtime id, not Thread::cid | g18-m5 | PRESENT | FIX | trust.cc adopt; harmless today; minors-d: not done; no observable effect, so no failing test, and it touches the ctid mapping in adoption | ctid := cid when adoption is touched next (after scale-spill) | 0.5 |
| 65 | overflowed watch list rescans the trace on every write | g18-m6 | PRESENT | PERF | unreachable today | perf backlog | — |

### Gates 19-25 (fds, mutexes, agent API A1-B)

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 66 | eventfd count ≥ 2^63; a failed copy left the claim "exhaustive" | g19-m1,m2 | FIXED | — | commit "Gate 19 minors": unsigned parse; copy failures make the summary not exhaustive | — | — |
| 67 | fds 0-2 never checked for refusal | g19-m3 | FIXED | — | f218c10 (minors-a): 0-2 checked; window-fd-std-socket.c | — | — |
| 68 | an unreadable /proc entry counts as "no peer" (and no /proc: no refusal) | g19-m4 | FIXED | — | 9731ee6 (minors-a): no /proc: the claim notes a loss (LOSS_SHARED); not testable here (no way to hide /proc unprivileged) | — | — |
| 69 | pipe copy packs data into fewer buffers | g19-m5 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 70 | chan_replace keeps only O_NONBLOCK | g19-m6 | FIXED | — | f218c10 (minors-a): O_APPEND, O_ASYNC (owner, signal) kept; window-fd-flags.c | — | — |
| 71 | epoll_wait with small maxevents returns the first entries | g19-m7 | PRESENT | DOC | old behaviour | doc (randomized execution can starve a descriptor); rotate if it matters | 0.1 |
| 72 | "compare.py 184 OK" is a subset; say so in reports | g19 | PRESENT | DOC | process | step-report template | 0.1 |
| 73 | failed-trylock word/event multiplicities | g20-m1 | OBSOLETE | — | word encoding removed (step 13) | — | — |
| 74 | randomized execution can't follow -g executions where a trylock reads a stale held write | g20-m2 | FIXED | — | 9761aa7 (minors-d): divergence hint for a -g trylock script in randomized execution; 89fb3d2 scripts.md §5 | scripts.md §5: "such -g bugs do not replay in randomized execution" | 0.1 |
| 75 | chainCandidates quadratic in a thread's failed trylocks | g20-m3 | FIXED | — | 73dc635 O(threads) bounds | — | — |
| 76 | gate 21 fixed minors: t1 ids, `thread #1`, `thread /`, Python anchoring, reply shapes, run_until thread= typos; at:"-" for create/join (gate 23 M4) | g21-1,2,3,4,18,19 | FIXED | — | 30e3a00, 632e5a7 | — | — |
| 77 | `mem SYM+OFF:SIZE` over part of an atomic drops `atomic` | g21-5 | UNKNOWN | — | not re-checked | — | 0.5 |
| 78 | `mem 0xffffffffffffffff:8` says "no symbol" | g21-6 | UNKNOWN | — | not re-checked | parse error for > 2^63 | 0.25 |
| 79 | long demangled names truncated (1024) without saying so; 17 KB frames in `threads` | g21-7,8 | FIXED | — | 3d2b2c7 (minors-b): cut names end with "...(truncated)"; sym-truncated.cc. Frame size in `threads` (session.cc) not capped | mark "truncated"; cap frame names | 0.5 |
| 80 | 256 MB mapping failure degrades names silently | g21-9 | UNKNOWN | — | not re-checked | note in the reply's `stacks` | 0.25 |
| 81 | `__memcpy_chk` skips WRAPPED | g21-10 | FIXED | — | libc-internal.c:243 wraps `__memcpy_chk` | — | — |
| 82 | `=user` without -g instruments every function | g21-11 | FIXED | — | e6e6d1b (minors-c): documented | — | — |
| 83 | isSystemFile is `/usr/` only | g21-12 | PRESENT | DOC | CDSPass.cpp:3327 | doc: programs under /usr/src get no user events | 0.1 |
| 84 | lost-frame counters pop unmatched; name depth > 64; names > 1000 chars | g21-13,14 | UNKNOWN | — | not re-checked | — | — |
| 85 | `main::$_N` lambda numbering shifts on edits; std::function/virtual threads named `thread`; `__clang_call_terminate` as a user frame; noisy std::async names | g21-15,16,17,LLM | FIXED | — | e6e6d1b (minors-c): documented | — | — |
| 86 | the pass's `_ZNSt6threadC1/C2` prefix also matches move/default ctors (stale site) | g21-20 | FIXED | — | c11tester-llvm 06e28cc (minors-b-pass): C1I/C2I only; pass-thread-move-site.cc | match the templated ctor (`C1I`/`C2I`) only | 0.5 |
| 87 | constraint: a plugin with cds_thread_site needs a matching libmodel | g21-C | FIXED | — | 0b6ba37 (minors-b): README line | README line (or a weak reference) | 0.1 |
| 88 | constraint: names depend on the creating thread | g21-C | FIXED | — | 30e3a00 docs: determinism caveats | — | — |
| 89 | events build slows session window exploration ~20% | g21-C | PRESENT | PERF | not re-measured | perf backlog | — |
| 90 | gate 22 fixed minors: lock label, deadlock end, `ms` everywhere, hang-up while forking; pick's last step checked | g22-1,2,3,9,(4) | FIXED | — | e905c83 | — | — |
| 91 | `pick 2` on a read takes a random rf and does not echo it | g22-m4 | FIXED | — | e510483 (minors-c): pick replies `taken` (the steps with their rf); session-pick-races.c | — | — |
| 92 | `choices` consumes a command number (changes later seeds) | g22-m5 | NOT REPRODUCIBLE | — | minors-c: `choices` leaves later seeds unchanged (same trace hashes with and without it) | — | — |
| 93 | a kept restore never checks file writes | g22-m6 | FIXED | — | 9731ee6 (minors-a): kept restore checks file writes, loss LOSS_FILE; kept-restore-file.c, window-fork-file.c | — | — |
| 94 | session dir grows one script per state | g22-m7 | FIXED | — | d8fec05 (minors-c): C11TESTER_SESSION_SCRIPTS cap (default 100000) drops the oldest state scripts and non-example window scripts, with a note; persist test_scripts_cap; gate 46 M2: the cursor's ancestors are never trimmed, abandoned branches newest first (003ac49, persist test_scripts_cap_dfs) | — | — |
| 95 | fork vs `--window-replay` randomized execution replies differ after a diverged continue | g22-m8 | UNKNOWN | — | not re-run | — | — |
| 96 | Python `Choices` empty list on an error reply; `branch()` finally hides the first error | g22-m10,m11 | FIXED | — | 55a9f53 (minors-c): choices() raises SessionError; branch() keeps the first error; persist test_client_errors | — | — |
| 97 | constraints: spin loops make the choice tree infinite; sockets refuse keeping; spawned child waits | g22-C | PRESENT | DOC | design | session.md | 0.1 |
| 98 | gate 23 fixed minors: stalled choices/random, all-held stall, rwlock/barrier stall reasons, grammar spaces/quotes, -late error text, stall given once; AF_UNIX path; fork-replay C++ | g23-1,2,3,4,6,8,13 | FIXED | — | 632e5a7, 2a25cb5, 7bf95e7 | — | — |
| 99 | scene asks for more threads of a query than exist | g23-m5 | FIXED | — | 55a9f53 (minors-c): the hint says N parts ask for threads matching Q; session-holds-now.c | — | — |
| 100 | `hold T at=POINT` replies held:false when POINT holds at the cursor | g23-m7 | FIXED | — | 55a9f53 (minors-c): held at once when the point holds at the cursor; session-holds-now.c | — | — |
| 101 | `continue K` ends with the window parent's holds | g23-m9 | FIXED | — | 55a9f53 (minors-c): an ended state drops finished threads' holds; session-holds-now.c | — | — |
| 102 | kernel-waiter wake through the hold filter could make a script diverge | g23-m10 | PRESENT | FIX | b0a9c0e stopped replies from waking; the filtered scheduler path still wakes (minors-c: not done, no reproducer yet) | record the wake as a step, or don't wake under a filter | 1 |
| 103 | deadlock among unheld threads reported as "stalled" while a held thread is runnable | g23-m11 | FIXED | — | 6ea3b0d (minors-a): reproduced; a lost wake-up under holds is a stall by design (a held thread may wake it), deadlock once released; documented; the stall reason named a semaphore "mutex 0x0": fixed; session-hold-lost-wake.c | — | — |
| 104 | scene failure hint picks the worst-reached part over a stall | g23-m12 | UNKNOWN | — | not re-checked | — | 0.25 |
| 105 | sched_filter through the GOT | g23-m14 | PRESENT | PERF | not measurable | — | — |
| 106 | author's batch: duplicate hold entries; replay inherits holds; func-event log misses/keeps 16 functions; probes via run_started; nested serve; point leaks; store() vs RMW; JSON "n" | g23-auth | UNKNOWN | — | not re-checked | one review pass of scene.cc | 2 |
| 107 | gate 24 fixed minors: rf-only pairs, file-table crash, plain read_from, default top, paging (skip=), >256 threads counted, sites_json linear, randomized execution() timeout/seed, HELD_MAX; runnable suggest commands; guide's hashtable.cc exists | g24-1,3,7,8,9,10,11,12,13,14,15 | FIXED | — | 6ec7922, f5fcd15, f32054f | — | — |
| 108 | full shadow ignores later locations; surviving pairs show unprotected:0 | g24-m2 | FIXED | — | 835112a (minors-c): pairs seen in executions with a full shadow carry `partial`/`partial_why`; conflicts-shadow-full.c | — | — |
| 109 | compressed debug sections give no lines (undocumented) | g24-m4 | FIXED | — | 835112a (minors-c): documented | — | — |
| 110 | `func:""` for inlined/header lines; non-inlined wrappers collapse | g24-m5,m6 | FIXED | — | 835112a (minors-c): documented | — | — |
| 111 | address-keyed shadow: heap reuse can pair unrelated objects | g24-m16 | FIXED | — | 835112a (minors-c): documented | — | — |
| 112 | conflicts off +2.1% on ms-queue | g24-m17 | PRESENT | PERF | — | perf backlog | — |
| 113 | constraints: user-built locks unseen; sites without call context; scheduler bias | g24-C | FIXED | — | 835112a (minors-c): documented | — | — |
| 114 | gate 25 fixed minors: end= warnings, unknown atom error, spin "needs" wording, stalls in the claim, fork-replay, Python errors, socket path | g25-2,3,4,5,7,10,11 | FIXED | — | 551b0a1, d9283c0, 2a25cb5 | — | — |
| 115 | `#K` on `at=` end points does not count the pending action at the opening | g25-m1 | FIXED | — | e0e0db3 (minors-a): documented: #K counts arrivals after the opening (a stop needs one action); window-threads.c EXPECT | — | — |
| 116 | oracle coverage: stalled executions not compared; end points only at= | g25-m6 | PRESENT | FIX | test/trust/window-oracle.py | add ora2/ora3 projections | 2 |
| 117 | `--window-at` with `--window-threads` logs a refusal at every hit | g25-m8 | UNKNOWN | — | not re-run | say it once | 0.25 |
| 118 | compat note for old saved sessions expecting a mutex refusal | g25-m9 | UNKNOWN | — | — | session.md compat note | 0.1 |
| 119 | Bug.explain thin (T1: ids, no assertion location) | g25-m12 | UNKNOWN | — | E1's explain may cover it | — | — |
| 120 | thread ids < 256; the 1 KiB `lines` buffer truncates many end points | g25-m13 | UNKNOWN | — | not re-checked | error on truncation | 0.25 |
| 121 | constraints: undecidable spin waits; claims relative to frozen threads; condvars refused | g25-C | PRESENT | DOC | documented | — | — |

### Gates 26-28 (E2, E1, F)

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 122 | gate 26 fixed minors: deep-path socket, same-name race, registry cleanup, logs, leaked dirs, build line, blank line, server SIGKILL, MCP descriptions/threads/packaging, permissions, wait default | g26-1..7,11,14..18,21 | FIXED | — | 2a25cb5, 341f48f, 92273b5; mcp.py:110 says default 60 | — | — |
| 123 | guide: "generated from the schema" | g26-m8 | FIXED | — | no longer in agent-guide.md | — | — |
| 124 | `wait` default is the latest job of any client | g26-m9 | FIXED | — | f8d0499 (minors-c): wait/job default is the client's own latest job, else the latest not observed; persist test_observer_jobs | — | — |
| 125 | observer jobs can evict unread controller replies | g26-m10 | FIXED | — | f8d0499 (minors-c): observed jobs in a ring of their own (16); persist test_observer_jobs | — | — |
| 126 | single-threaded server, SO_SNDTIMEO 10 s per reply | g26-m12 | UNKNOWN | — | not re-checked | — | — |
| 127 | POLLRDHUP (half-close) treated as gone | g26-m13 | FIXED | — | 0e0c34e (minors-c): a half-closed client's lines run and replies are delivered; persist test_half_close | — | — |
| 128 | bug scripts printed inside the session dir that `stop` deletes | g26-m19 | UNKNOWN | — | F's `bug save` copies; outcomes still print paths | doc line | 0.1 |
| 129 | `c11t.stop_all()` stops every session of the user, other agents' too | g26-m20 | FIXED | — | 5d5192b (minors-c): stop_all() stops this process's sessions (dir=, all=True for every one); persist test_stop_all; gate 46 m4: __init__ docstring (f78642d) | — | — |
| 130 | constraints: `_exit`/SIGKILL aborts the session; spinning jobs never end; registry in XDG_RUNTIME_DIR; idle | g26-C | PRESENT | DOC | documented (session.md idle) | — | — |
| 131 | process: reviewer kill harnesses remove only their own dirs | g26 | PRESENT | DOC | process | reviewer brief template | 0.1 |
| 132 | thread-exit store shown as a program event at a libc site | g27-m1 | FIXED | — | 99f8f88 (minors-d): reproduced (nptl_deallocate_tsd.c:73); now shown as "thread finish" | show it as "thread finish" | 0.25 |
| 133 | line-0 sites | g27-m2 | UNKNOWN | — | — | fall back to the symbolizer | 0.5 |
| 134 | condvars and heap objects not named in trace | g27-m3 | FIXED | — | 8d6bfe0 (minors-d): condvars and heap objects named in the trace; session-trace-names.c (15549b9 pins its epoch) | reuse F's heap-site names and the cv's symbol | 1 |
| 135 | read flagged stale when the missed write stored the same value; diff "different write" | g27-m4,m8 | UNKNOWN | — | f9a6676 rewrote staleness; same-value case not re-run | — | 0.5 |
| 136 | trace/explain/diff consume execution numbers (eN shifts) | g27-m5 | UNKNOWN | — | not re-checked | don't advance the counter for read-only commands | 0.5 |
| 137 | explain short names vs diff full names; fence explanation; plain_flow; slice noise | g27-m6,m7,m10,m11 | UNKNOWN | — | f9a6676 rewrote much of it | re-review with E1's regress programs | 1 |
| 138 | release sequence broken by a relaxed store gets no reason | g27-m9 | FIXED | — | f9a6676 names the release sequence's head | — | — |
| 139 | c11session leaves /tmp/c11session-* dirs; AF_UNIX path | g27-m12, g28-m12 | FIXED | — | 028d851 Session.close removes its dir; 2a25cb5 | — | — |
| 140 | conflicts-scene.cc / conflicts-reads.c depend on binary layout | g27-C1 | FIXED | — | 92ebe75 canonical pair order; be15002 | — | — |
| 141 | test scripts default CDSPASS to the stale c11tester-llvm/build plugin | after g26 | FIXED | — | 304a70c (minors-b): test/cdspass.sh, test/cdspass.py: $CDSPASS, else lib-next; missing stops | default to lib-next, or fail when the plugin lacks -cds-func-events | 0.5 |
| 142 | gate 28 fixed minors: corrupt JSON, steer for at=, flock, live markers, short fingerprints, executions listed, Session.close, moved with context; unmet run_until now fails a scene | g28-1,3,4,5,6,10,12,17,11 | FIXED | — | 028d851; storage.py:960 `_failed` | — | — |
| 143 | a scene saved after `continue K` that ends mid-window never replays exact | g28-m2 | UNKNOWN | — | 028d851 changed continue to groups; hold re-application not re-run | — | 0.5 |
| 144 | a copied store silently checks the original tree's binary | g28-m7 | FIXED | — | 16e2cf3 (minors-c): a moved store resolves its own program, lib and cwd, never the original tree's (StoreError instead); spilled prefixes expanded; store-verdicts moved, spilled | — | — |
| 145 | `$C11T_STORE` is one directory for every program | g28-m8 | FIXED | — | 16e2cf3 (minors-c): `$C11T_STORE/PROGRAM`; store-verdicts store_env; gate 46 m2, m3: `$C11T_STORE/PROGRAM-HASH`, the old layout used with a note (f78642d) | — | — |
| 146 | `map_check(timeout=)` unused; no per-scene budget; MCP map not a job | g28-m9 | FIXED | — | 50f971a (minors-c): per-scene budget, whole-check timeout (timed_out scenes unverified), MCP map as a job; store-verdicts budget | — | — |
| 147 | `auto_result` parses every scene after every explore | g28-m13 | PRESENT | PERF | — | index file | — |
| 148 | partial-budget result rechecked in new DFS order: noisy `changed` | g28-m14 | UNKNOWN | — | — | — | — |
| 149 | result keys unreadable; 150 KB results | g28-m16 | FIXED | — | 024b320 (minors-c): result groups keep named fields and no opaque key (storage.group_key); store-verdicts readable | — | — |
| 150 | describe.cc/session.py comments say store.py | g28-m15 | FIXED | — | no "store.py" left | — | — |
| 151 | constraint C1: re-found counts as a pass | g28-C1 | FIXED | — | e6e6d1b (minors-c): documented | — | — |
| 152 | store commands are not jobs; heap #K shifts with earlier allocations | after g28 | FIXED | — | 50f971a (minors-c): MCP map check is a job (heap #K: 028d851) | — | — |
| 153 | U3 finish=run | after g28 | FIXED | — | f068301 (window finish) | — | — |
| 154 | assessment: fix verification as a command; scheduled random/window switching | g28 | PRESENT | DOC | feature requests | roadmap, not this backlog | — |
| 155 | `explore` gives an empty bugs list for deadlocks | g32-m3 | FIXED | — | repro: dl.c window explore lists the deadlock in "bugs" | — | — |

### Gates 29-35 (timeouts, condvars, hash, futex, replay, asm, hangs)

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 156 | Recorder writes `timeout` on every randomized execution timeout; older builds can't parse | g29-m1 | FIXED | — | 89fb3d2 (minors-d): documented; `requires timeout` now lets old builds refuse clearly (9761aa7) | scripts.md | 0.1 |
| 157 | TimedWait built on the fast path | g29-m2 | PRESENT | PERF | — | — | — |
| 158 | futex deadline 1-2 µs earlier; timed_join with cid ≥ 4096 takes a mark | g29-m3,m4 | PRESENT | DOC | — | — | — |
| 159 | -g TIMEOUT_WAIT grant script does not replay under -g | g29-m5 | UNKNOWN | — | not re-run | a step naming a TIMEOUT_WAIT thread grants it | 1 |
| 160 | nested -g take() overwrites the outer block region | g29-m6 | UNKNOWN | — | not re-checked | save/restore the region | 0.5 |
| 161 | C1: resumed TIMEOUT_WAIT in a window diverges on continue | g29-C1 | PRESENT | DOC | clear error | — | — |
| 162 | randomized execution timed-lock micro-benchmarks +2.4-3.7%, msqueue -g +2.8% | g29 | PRESENT | PERF | deferred by the user | perf backlog | — |
| 163 | P7 destroy/reinit: -g scripts fail in randomized execution | g30 | FIXED | — | 715cd64 m1: cond_destroy frees the cv, -g forgets the location (script-cv-reuse.c) | — | — |
| 164 | parked cv waiter shown `ready`; condsync test; doc of randomized execution's waiter list | g30 | FIXED | — | 1bf86eb minors | — | — |
| 165 | constraints: counting retry loop never trips -T; randomized execution scripts under -g fail for condvar/mutex | g30-C | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 166 | `set_thread_operand` unconditional on notify_one | after g30 | OBSOLETE | — | word encoding removed | — | — |
| 167 | C2: zone raises minimum ulimit -v | g31-C2 | FIXED | — | scripts.md:276: zones not reserved under ulimit -v < 2 GB | — | — |
| 168 | C3/C4/C5: MAP_FIXED_NOREPLACE in the zone; ulimit -s unlimited; 16 KB less stack | g31-C | FIXED | — | 89fb3d2 (minors-d): documented, scripts.md 3.2.1 | scripts.md 3.2.1 | 0.25 |
| 169 | tj_done keyed by first-use ordinal | g31-m1 | FIXED | — | 8d6bfe0 (minors-d): named tj_done[cid] in comments and trace; hash key kept as first-use ordinal for hash identity (documented 89fb3d2) | key it by cid | 0.5 |
| 170 | 128-library cap | g31-m2 | UNKNOWN | — | 156d167 made the alias table growable; MAX_LIBS not re-checked | — | 0.25 |
| 171 | TLS over 14 KB disables padding | g31-m3 | PRESENT | DOC | — | doc | 0.1 |
| 172 | "the tool changed" can mask a behaviour change | g31-m4 | FIXED | — | b45d761 (minors-c): storage side (`_exact`: "the tool, or the program's behaviour, may differ"); controller.cc wording not touched | — | — |
| 173 | a partly reserved zone counts as complete | g31-m5 | UNKNOWN | — | — | — | 0.25 |
| 174 | stale "release (or stronger)" comments | g32-m1 | FIXED | — | ea20f30: release RMWs only | — | — |
| 175 | CMP_REQUEUE word read outside the queue lock | g32-m2 | PRESENT | DOC | effect EAGAIN vs wake-all only | comment | 0.1 |
| 176 | futex EAGAIN retry loops never end under -g | g32-m4 | FIXED | — | 4af9a7c (minors-a): documented | — | — |
| 177 | constraints: no spurious futex wakes in -g; libstdc++ 15 layout rule | g32-C1,C3 | PRESENT | DOC | — | — | — |
| 178 | REQUEUE modelled as wake-all | g32-C2, g37-m6 | FIXED | — | TI-32 (a1a36ee, c091532): requeued waiters move queues | — | — |
| 179 | a cursor reply gives only the first race | g33-m3 | FIXED | — | e510483 (minors-c): `race_count` and `race_list` (up to 8 distinct); session-pick-races.c; gate 46 m5: race_count exact past 8 (f78642d, session-race-count.c) | — | — |
| 180 | following a -g -G script stops at the first race with no -G note | g33-m4 | FIXED | — | 9761aa7 (minors-d): divergenceHint() names the -G cause; script-hints.c | divergence hint (pattern P2) | (P2) |
| 181 | `cut-off` with script version still 1 | g33-m5 | FIXED | — | 9761aa7 (minors-d): `requires` header, unknown words refused at parse end; 89fb3d2 version policy; script-checks.c | version policy (pattern P2) | (P2) |
| 182 | race buffer 128 vs 160 | g33-m7 | UNKNOWN | — | — | one constant | 0.1 |
| 183 | gate 33 fixed minors: cv memory, store race, race identities | g33-m1,m2,m6 | FIXED | — | 715cd64 | — | — |
| 184 | pass: CC_SET comments, asm goto, wide eax, xchg/not flags, unused field | g34-1,2,3,5,6 | FIXED | — | c11tester-llvm 44e5882, e0dc773 | — | — |
| 185 | pass: setz in a separate asm statement reads clobbered flags, no warning | g34-4 | FIXED | — | c11tester-llvm 6924a09 (minors-b-pass): warns on an asm whose first instruction reads the flags; test/warn.sh, pass-asm-flags-split.c | warn on a flag-reading asm with no flag-setting instruction | 0.5 |
| 186 | ck's mov loads/stores unmodelled: README line | g34-7 | FIXED | — | 0b6ba37 (minors-b): README line | add the line | 0.1 |
| 187 | runtime: misleading note on instrumented programs; single-thread replay tests | g34-8,10 | FIXED | — | 09753df (note wording, ext-write-own-stale.c) | — | — |
| 188 | asm-site note stops silently after 64 sites | g34-9 | FIXED | — | 0abdf98 (minors-b): "more sites; only the first 64 are noted", once; asm-note-cap.c | say "and more" once | 0.1 |
| 189 | t08/t11 spin locks at -O0 stall under -g | g34-obs | UNKNOWN | — | — | — | — |
| 190 | got_protect page protection; exit status after joins; --random-mem cgroup | g35-m1,m4,m6 | FIXED | — | 6925735 | — | — |
| 191 | strerrordesc_np needs glibc ≥ 2.32 | g35-m2 | FIXED | — | 0b6ba37 (minors-b): README requirements | README requirements | 0.1 |
| 192 | at_quick_exit handlers registered before the model never run | g35-m3 | PRESENT | DOC | — | with row 22 | 0.1 |
| 193 | Halide lost_wakeup100 dies of memory in a session | g35-m5 | UNKNOWN | — | 6925735 made a session's record limit follow the heap; not re-run | re-run once | 0.5 |
| 194 | std::thread threads show "(no source position)" in cut-off reports | g35-m7 | UNKNOWN | — | — | use the thread's site | 0.5 |
| 195 | replaying a 7.1M-action script diverges | g35-m8 | UNKNOWN | — | TI-24..30 fixed since; not re-run | — | — |
| 196 | writer.c relaxed spin vs endless writer quadratic in randomized execution | g35-C | UNKNOWN | — | TI-14's floor (9526322) may cover it; not re-measured | re-measure | 0.25 |
| 197 | constraint: ArangoDB/V8 under ulimit -v 8 GB; V8 RPATH | g35-C | PRESENT | DOC | — | benchmark notes | — |

### Gates 36-42 (finish, step 13, scale, symtab, replay TIs, prefix, robust TIs)

| # | Item | Gate | Status | Class | Evidence | Suggested fix | Effort |
|---|---|---|---|---|---|---|---|
| 198 | finish: an explicit -b equal to the default is treated as unset; scFeasible's noteCut in a finish weakens the claim; blocked definition | g36 | FIXED | — | already on next: 3205319 (trustboundset; noteCut gated on !finishing); re-checked in minors-a (-b 100000 says "(-b)") | — | — |
| 199 | `fin_taken` never reset; too-long comment reworded | g36 | PRESENT | DOC | harmless | — | — |
| 200 | C1 finish cost (TI-29 on finishes with SC); C2-C4 | g36-C | PRESENT | PERF | — | wall-clock bound for finishes | — |
| 201 | `window-oracle.py --threads` fails on futex programs; no futex/sem programs in oracle suites | g37-m1 | PRESENT | FIX | tests | add a5/s3 once the oracle reads the wake's notifier | 1.5 |
| 202 | sem_getvalue and failed trywait synchronize | g37-m3 | FIXED | — | d94f8ae (minors-a): peeks and failed trywaits synchronize nothing (sem_sync); sem-getvalue-race.c, sem-trywait-fail-race.c, sem-peek-relseq.c | — | — |
| 203 | stored sem/futex window results come back `changed` through blocked/pruned/stalled groups | g37-m5 | FIXED | — | b45d761 (minors-c): only blocked/pruned/stalled groups differ, same bugs, another libmodel: "tool changed", not changed; store-verdicts tool; gate 46 M1: only when the program is the same build (e34dafc, store-verdicts tool_edit) | — | — |
| 204 | gate 37 fixed minors: word-encoded scripts hint, `--prim=word` names the script, `-x` usage | g37-m2,m4,m7 | FIXED | — | c091532 | — | — |
| 205 | fixed-seed randomized execution changes after a >64 drop; "draws are what they were" comment | g38-m1 | FIXED | — | 3a8beae (minors-d): comment fixed; 89fb3d2 documented | fix the comment; scripts.md: seeds don't reproduce across builds, scripts with rf= do | 0.25 |
| 206 | glued pre-merge scripts can pick differently | g38-m2 | FIXED | — | 89fb3d2 (minors-d): documented with 205 | with 205 | (205) |
| 207 | TI29_CHECK `_Exit(98)` also when SCCheck gave up | g38-m3 | FIXED | — | 4e8db6f (minors-b): no _Exit(98) when gave up (check build only, compiled) | `&& !sc->gaveUp()` (check build only) | 0.1 |
| 208 | floor off whenever any fence exists; randomized execution with SC fences super-quadratic | g38-m4, g41 | PRESENT | PERF | — | floor with SC fences only | — |
| 209 | symbol names depend on free heap (half/quarter thresholds) | g39 | PRESENT | FIX | symbols.cc:443 `room/2`, :524 `room/4` | decide before the snapshot from the binary (count pass; SymEnt array in its own mapping) | 3 |
| 210 | partial table after a killed probe | g39 | FIXED | — | 1be4b88 | — | — |
| 211 | uncached demangle: every lookup demangles every symbol; 1024 vs 4096 buffer; doubling needs 3/4 of the room | g39 | PRESENT | PERF | symbols.cc:221 tmp[1024] | one buffer size; perf backlog | 0.25 |
| 212 | mapping visible in maps; reopened module leaks; sym_prepare opens system libs; big-symtab.cc 10 s | g39 | PRESENT | DOC | — | doc / perf | — |
| 213 | TI-30: MREMAP copies, 2.4% earlier cut-off at 3 GB | g40-m1 | PRESENT | PERF | — | perf backlog | — |
| 214 | TI-30 holes doc; zone bump on in-place growth; TI-27 doc in sessions | g40-m2,m3,m5 | FIXED | — | 8459d97, 6373378 | — | — |
| 215 | `cursor_fields`/`until_reply` drop the race message on divergence | g40-m4 | UNKNOWN | — | 6373378 reworked divergence per command | — | — |
| 216 | lazy adoption opens windows eager refuses | g41-m1 | FIXED | — | 735ef80 walk-time refusal | — | — |
| 217 | exhaustive printed with PREFIX DID NOT REPEAT; "never opened" after too-long | g41-m2,m3 | FIXED | — | trust.cc:2598 NOT verified; window.cc:480 | — | — |
| 218 | `-m` changes randomized execution schedules; explain labels shift under -m | g41-m4,m7 | PRESENT | DOC | pre-existing | doc: -m runs are not comparable by seed | 0.1 |
| 219 | ensureFullPrefix adopts everything when any SC fence exists | g41-m5 | PRESENT | PERF | — | after scale-spill | — |
| 220 | prefixActBySeq MCHECK does not stop; callers don't handle NULL | g41-m6 | UNKNOWN | — | 735ef80 fixed M2's NULL; others not re-checked | — | 0.25 |
| 221 | -m keeps every chain action; windows over lock-heavy prefixes super-quadratic | g41-C | PRESENT | PERF | scale-spill is changing -m chain collection | after scale-spill | — |
| 222 | allocator checks missing on timedlock/clocklock and rwlocks (destroy returns 0) | g42-m4 | FIXED | — | 754d311 (minors-a): ALLOC_PASS on destroy, timed/clock locks, rwlocks; preload-allocator-rw.c | — | — |
| 223 | a program's mutex wrapper defeats TI-16 | g42-m5 | PRESENT | DOC | — | TI-16 note | 0.1 |
| 224 | TI-8 may leave libgcc's object_mutex held (-G) | g42-m7 | PRESENT | DOC | rare | — | 0.1 |
| 225 | randomized execution-recorded futex scripts never replay under -g | g42-m8 | FIXED | — | 9761aa7 (minors-d): divergence hint (futex case has no regress test; generic hint checked by hand); 89fb3d2 scripts.md §5 | scripts.md §5 and the divergence hint (P2) | 0.25 |
| 226 | a futex syscall before the model exists goes to the kernel | g42-m9 | PRESENT | DOC | — | — | 0.1 |
| 227 | gate 42 fixed minors: willWrite, qmove_idx, allocator note, print_trace faults | g42-m1,m2,m3,m6 | FIXED | — | a1a36ee, 2a67fce, 2579f76 | — | — |

## Patterns, one fix each

**P1. "The claim says exhaustive, but ..."** Rows 33, 47 (major), 48, 67, 68, 93, 115, 198, and earlier the fixed
g19-m2 and g41-m2. Each is a lossy condition that reaches the claim through its own path, or not at all. The fix: one
shared-memory "loss" record next to `snapshot_nest_copy_failed`, with `note_claim_loss(kind, detail)` called by every
lossy path (an fd shared by executions, a prefix that fails the linearization check, a finish's cut, a -W budget used by
the prefix, a kept restore after a file write). `cutSummary`, `claim` and the explore reply all read that record, so a
new lossy path cannot forget the claim.

**P2. Replay verdicts and divergence messages.** Rows 11, 17, 18, 19, 20(f), 51, 156, 172, 180, 181, 205, 225, and the
randomized execution→-g constraints in rows 74 and 165. Fix:
- one option table in main.cc that drives both parsing and `script_options`, so every option that changes semantics
  (`--random-sc`, ...) is recorded;
- a `requires` header line listing the directives a script uses (cut-off, timeout, sc-free), so an older libmodel says
  "needs a newer libmodel" instead of "unknown directive";
- one `divergence_hint()` that, on any divergence, checks the known non-replayable directions (randomized execution→-g with futex,
  condvar or trylock steps; a -G recording; a build change; an option mismatch) and appends one sentence;
- `expect-bug`, and `end stop` recorded faithfully.

**P3. Option and number parsing.** Rows 13 (major), 14, 40, 78. Fix: one checked parser for integers (sign, range, no
trailing junk) used by the CLI, the options line and the session commands, and `exit(EXIT_FAILURE)` on every option
error.

**P4. Unstable or raw identities.** Rows 21, 134, 169, 209, 57. Fix: one location-naming function (symbol+offset,
`heap(T:site#k)+off`, `libmodel+off`, `tj_done[cid]`), the one race_id already uses, called by script comments, trace,
lock messages and the trace hash's libmodel statics.

**P5. Python store and server ergonomics.** Rows 129, 144 (major), 145, 146, 149, 203. One pass over storage.py and
server.py.

**P6. Docs.** About 40 DOC rows are one or two lines each. Collect them in each batch's doc files (below) rather than
in a separate doc batch.

## Fix plan (4 batches)

Batches A-C are independent. session.cc is touched only by C. D waits for scale-spill.

### Batch A: claims and missed bugs (runtime), ~5 h
Majors first: rows 47 and 202. Then rows 67, 68, 70, 93, 33, 27, 198, 115, 31, 222, and P1's shared loss record.
- 47: deadlock check among non-stopped threads before the stops rule (model.cc). Test: dlx.c as a session regress test.
- 202: semaphore peek as a relaxed chain read (sysfutex.cc). Test: sg.c (`EXPECT: -g => Data race`).
- P1 record: snapshot.cc (next to `snapshot_nest_copy_failed`), trust.cc `cutSummary` only, window.cc summary.
- Docs: windows.md (rows 33, 35, 49, 60, 69), genmc-mode.md (rows 7, 22-24, 28, 29, 53, 63, 165, 176).
- Files: model.cc, sysfutex.cc, pipe.cc, snapshot.cc, trust.cc (`cutSummary`, `scFeasible`'s noteCut, `spuriousCount`
  note only; not the adopt code), window.cc, scene.cc (row 115), pthread.cc (row 222), doc/windows.md,
  doc/genmc-mode.md, test/regress/.
- If time allows: rows 50 (a test for the sc-free coherence edges) and 103 (a deadlock reported as stalled under holds).

### Batch B: CLI, messages, small runtime fixes, the pass, ~4 h
Major first: row 13. Then rows 14, 78, 25, 17, 18, 20(f), 51, 57, 54, 55, 56, 79, 172, 188, 207, 2/3, 141, and in
c11tester-llvm rows 86 and 185.
- P3 parser and the exit status (main.cc); the P2 option table (main.cc `script_options`); the "script execution"
  line and the `end stop` stop point (controller.cc).
- Files: main.cc, controller.cc (messages and end stop only), threads.cc, window.cc (row 55's script path only),
  snapshot.cc (row 54's NEST_MAX only; coordinate with A), symbols.cc (row 79), model.cc (signal print, asm note cap; a few
  lines away from A's edit in model.cc: land A first or rebase), common.cc, trust.cc (TI29_CHECK line only),
  test/regress/run.sh and the test/trust and test/hybrid scripts' CDSPASS defaults, README.md,
  c11tester-llvm/CDSPass.cpp.

- **Done (branch minors-b, c11tester-llvm minors-b-pass):** rows 2, 3, 10, 13, 14, 17, 18, 20(f), 25, 51, 56, 57, 79,
  86, 87, 141, 172, 185, 186, 188, 191, 207 FIXED (commits in the rows).  Left: 54 (NEST_MAX depth; snapshot.cc nest
  code, needs a synthetic nest or a drop to depth 1), 55 (window scripts' directory and W's message: changes the
  default location that tests and doc/windows.md use; the message is in the recorder, script.cc), 78 and 40
  (session.cc: batch C).

### Batch C: agent surface (Python, session protocol), ~4-5 h
Major first: row 144. Then rows 145, 129, 203, 172 (storage side), 146/152 (per-scene budget, map as a job), 149, 39,
40, 94, 102, 108, 127, 179, and the UNKNOWN session rows 91, 92, 96, 99-101, 124, 125 (check each; fix the cheap ones).
- Files: python/c11t/storage.py, server.py, mcp.py, session.py, session.cc (pick, random/explore N, race list, session-dir
  pruning), sessionserver.cc (half-close), scene.cc (row 102's filter wake; A edits scene.cc row 115 only), conflicts.cc
  (row 108), doc/session.md, doc/agent-guide.md (rows 82, 85, 109-113, 151).

### Batch D: after scale-spill (script.cc Recorder, trust.cc adopt, -m chains), ~4-5 h
Do this after scale-spill merges. It touches the Recorder and adoption code that branch is changing.
- Rows 11 (`expect-bug`), 12 (cwd at startup), 15 (path truncation), 19 (`end stop` recording), 21 (location names in
  comments, P4, with row 134's trace names and row 169's tj_done key), 16 (re-check the parent-side append against
  the new spill), 48 (linearization check at adoption), 32 (refusal text), 64 (ctid := cid), and P2's `requires`
  header and `divergence_hint()` (rows 180, 181, 225).
- Perf rows 219 and 221 go to scale-spill's own follow-up, not here.
- Docs: scripts.md (rows 5, 20, 74, 156, 168, 181, 205, 206, 225).
- Files: script.cc, script.h, controller.cc (divergence hint; B has landed by then), trust.cc (adoptPrefix/adoptFinish
  refusal and certification), trace.cc, tracehash.cc, doc/scripts.md, test/regress/script-*.c.

### Not in a batch
- PERF rows (1, 34, 61, 65, 89, 105, 112, 147, 157, 162, 200, 208, 211, 213, 219, 221) go to the perf backlog.
- A fifth batch if there is room (about 6.5 h, no overlap with A-D except symbols.cc after B): row 209 (symbol names
  independent of the heap, 3 h, symbols.cc), and the oracle coverage rows 116 and 201 (3.5 h, test/trust only).
- The UNKNOWN rows not assigned above (36, 41-43, 52, 62, 77, 80, 84, 95, 104, 106, 117-120, 126, 128, 132, 133,
  135-137, 143, 148, 159, 160, 170, 173, 182, 189, 193-196, 215, 220) each need a reproducer. Leave them for the final
  review's rerun of the gate reproducers. Each batch should close the UNKNOWN rows in the files it already touches.
