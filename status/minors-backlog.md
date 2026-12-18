# Minors backlog (for the large review at the end of the hybrid effort)

Policy (user, 2026-12-11): one gate review per diff; only majors are fixed during the effort. Minors go here, one line each, with a pointer to the gate report that has the details.

## From gates already merged
- gate9 M1: `spuriousCount()` scans the whole graph on every weak CAS; keep a running count (review/gate9-wbudget.md).
- gate10b A: Go-style auxv walkers see an empty auxv after the guard is removed (review/gate10-hyb1.md). **FIXED (minors-b e467b5f)**
- gate10b B: the zeroed guard appears as about 30 empty entries in /proc/self/environ. **FIXED (minors-b e467b5f)**
- gate10b D: the trace-hash key of argv/env strings changes when a variable is inserted before it (document). **DOCUMENTED (minors-d 89fb3d2)**
- gate12: shadow memory grows at 8 B per byte for huge memops; the >62-thread memop gives expanded records (review/gate12-memop.md). **DOCUMENTED (minors-a 4af9a7c)**
- TI-14: relaxed RMWs look quadratic. TI-16: jemalloc preload. TI-17: iris lfringbuffer. TI-20: libmodel memcpy binds to the program's (beyond what step 2 fixes). See tool-issues.md.

## Step 2 (hyb2-ctrl), gate 11c leftovers
- C3: `expect-outcome buggy` accepts any bug; let it name the bug, and print which bug fired. **FIXED (minors-d 9761aa7)**
- C4: a relative --record/--replay path is resolved at model start, not at process start. **FIXED (minors-d 6a70861)**
- C5: a bad option value prints usage and exits 0. **FIXED (minors-b 7178a15)**
- C6: parser leftovers (`-w -5`, extra tokens, `--seed` shown as -s, `@dir/f.c:N`, a 0-byte script gives rc 0). **FIXED (minors-b 7178a15, e3861c0; `@dir/f.c:N` minors-d 9761aa7)**
- C7: a script path over 1024 bytes is truncated; a getcwd failure is silent. **FIXED (minors-d 6a70861)**
- C8: the parent-side append can duplicate a chunk or touch an inconsistent mspace (theoretical). **duplicate chunk FIXED (minors-d 1fa0328, e87cc18); abandon still allocates in the mspace**
- C9: message consistency (rmw vs cas-read; "ok" printed after "failed"; the cas-fail text omits the value). **FIXED (minors-b 90a024a)**
- C10: `end stop` runs one more action after a divergence. **FIXED (minors-b 94f48b1)**
- C11: recording a replay that stopped early writes `end random`. **FIXED (minors-d 9761aa7)**
- Doc and UX (a)-(j) from the step 2 author's final report: the -g `finish` claim; `val:0` matching the initial value; scheduling heuristics; `@prog.c` without a line; hex line numbers; no line when `end random` takes over; `--exec` override note; buggy exit code; "must be impossible" assertions; misc. ((f): **FIXED minors-b 90a024a**; (a)(b)(c)(h)(i) **DOCUMENTED minors-d 89fb3d2**, (d)(e) **FIXED 9761aa7**, (g) **FIXED a28aad2**, (j) partly obsolete)
- Lock locations in comments are raw addresses. **FIXED (minors-d 8d6bfe0)**
- TI-20 remainder: calls from libstdc++ and libgcc_s can still reach the program's definitions. **FIXED (minors-b README 0b6ba37, documented)**

## Gate 13 (fix11-misc, merged), minors 1-8 (review/gate13-misc.md)
- on_exit handlers and thread_local destructors don't run at a thread's exit(). **DOCUMENTED (minors-a 4af9a7c)**
- -g: a thread's exit after main returned runs pre-model static destructors; a sentinel handler would stop that. **DOCUMENTED (minors-a 4af9a7c)**
- Two threads exiting at once: status attribution (`exit_status` is a single static). **DOCUMENTED (minors-a 4af9a7c)**
- The exit status is not masked with & 0xff. **FIXED (minors-b 4ecdf06)**
- quick_exit from a thread ends the run silently (rc 0).
- -g executions bounded after an exit are counted as complete. **FIXED (minors-a ab6858b)**
- Fd visibility: close() on a runtime fd returns 0; the runtime fds show in /proc/self/fd; F_DUPFD skips them; RLIMIT_NOFILE lowered mid-run. **DOCUMENTED (minors-a 4af9a7c)**
- With RLIMIT_NOFILE < 64 the old placement is used (not documented). **DOCUMENTED (minors-a 4af9a7c)**

## Gate 14 (hyb3-window, step 3) minors (review/gate14-hyb3.md)
- `--window 0` is refused when main's first operation is a primitive.
- `--window-at` can't match pthread_create/join lines. **FIXED (minors-a b5006f2)**
- The refusal message "reads from a write that is not in the prefix" is cryptic. **FIXED (minors-d 1890e9a)**
- `-W` counts the prefix's spurious CAS failures against the window's budget. **FIXED (minors-a 8bc344b)**
- A window session at `--window 0` is about 15% slower than -g.
- call_once/pthread_once before main's first model action runs natively. **DOCUMENTED (minors-a 4af9a7c)**
- eff_writes keeps counting past -b.
- uninit-barrier: `--window 0` differs from -g.

## Gate 15 (hyb4-protocol, step 4) minors
- The 12 minors and 9 usability friction points listed in review/gate15-hyb4.md. Main ones:
  - the doc lacks build instructions;
  - thread numbers have to be inferred;
  - inlined call-site lines don't match `at=`;
  - spin-assume "blocked" outcomes look like deadlocks;
  - `expect foo` reads past its argument's end;
  - the client's close() leaks the socket on error paths.
- Step 4 author's limitations: no final memory values in outcomes; near-unique groups on busy structures (coarser grouping needed); debug line 0 at -O1; one driver per window kept in the model heap.
- Step 4 author's leftovers after the gate 15 fixes:
  - `at=` on inlined call sites;
  - `pick rf=` on a step with no read; **not reproducible: every step is checked (minors-c e510483 pins it)**
  - int casts on large arguments; **FIXED (minors-c e510483)**
  - replay/record paths are logged;
  - program arguments aren't saved in session files;
  - failed commands in batch mode aren't counted;
  - a disconnect is noticed only at the next reply;
  - the client's close()/kill() cleanup.

## Gate 16 (hyb5-sc, step 5) minors (review/gate16-hyb5.md)
- sc_certified can be true when the execution order isn't a psc linearization (about 50 of 3000 on joined psc-wb-fixpoint); the window then prunes everything and says "modulo prefix-first". **FIXED (minors-d 1890e9a: refused at adoption)**
- window-oracle `--window-no-cut` fails on g147_CO and g273_CO (fence edges fix the prefix's mo). **DOCUMENTED (minors-a 4af9a7c)**
- sc-free path: a forced priorset can drop coherence edges. **NOT REPRODUCIBLE (minors-a: 0 hits instrumented)**
- `--random-sc=c11` isn't written to a script's options line. **FIXED (minors-b 6f11631)**
- Doc wording: the losses come from S contradicting porf, not hb; genmc-mode.md overstates.
- Constraint: S = execution order loses some RC11-allowed outcomes (lit/iriw_lost.c; 1 of 360 random programs). **DOCUMENTED (minors-a 4af9a7c)**

## Gate 17 (hyb6-fork, step 6) minors (review/gate17-hyb6.md)
- Nesting depth > 1 is unreachable: windows fork only at depth 0. The NEST_MAX/multi-level code is untested.
- When W is killed, the death message names a child's script, and window .scr files land in the cwd. **FIXED (minors-d 9e82034; .scr in the cwd documented 89fb3d2)**
- OUT_LEVELS and NEST_MAX should be one constant. **FIXED (minors-b 6e105fe)**
- raise(SIGSEGV) prints si_uid/si_pid as the fault address (predates step 6). **FIXED (minors-b 0abdf98)**
- Docs: name --window-replay as a workaround.
- Constraints: raw clone doesn't carry robust-futex lists, POSIX timers, ITIMER_VIRTUAL/PROF or pending signals; long-prefix windows need C11TESTER_HEAP_MB. **DOCUMENTED (minors-a 4af9a7c)**
- Step 6 author's limitations: per-child cost is linear in the prefix (the porf view; keep the prefix rows once); continue/restore/replay still replay.

## Gate 18 (hyb7-await, step 7) minors (review/gate18-hyb7.md)
- m1: the in-window grant can repeat executions (7 complete, only 2 distinct) on a mixed prefix/window tryrdlock iteration.
- m3/m4: plain stores or memset to a primitive word don't wake parked waiters (that is a reported race). **DOCUMENTED (minors-a 4af9a7c)**
- m5: adoption sets the canonical id from the runtime id, not Thread::cid.
- m6: an overflowed watch list rescans the trace on every write (unreachable today).

## Gate 19 (hyb12-fd, step 12) minors (review/gate19-hyb12.md)
- fds 0-2 are never checked for refusal; an unreadable /proc entry counts as "no peer". **FIXED (minors-a f218c10, 9731ee6)**
- The pipe copy packs data into fewer buffers, so a pipe full by buffer count accepts a non-blocking write in the copy. **DOCUMENTED (minors-a 4af9a7c)**
- chan_replace keeps only O_NONBLOCK. **FIXED (minors-a f218c10)**
- epoll_wait with maxevents smaller than the ready count always returns the first entries (old behaviour).
- The "compare.py 184 OK" in step reports is the litmus + data-structures subset, not the full corpus; say so in reports.

## Gate 20 (hyb8-mutex, step 8) minors (review/gate20-hyb8.md)
- m1: the failed-trylock hb divergence changes multiplicities, not outcome sets (trysig3.c: word c=18, event c=22).
- m2: randomized execution cannot follow -g executions where a trylock fails by reading a stale held write; such -g bugs won't replay in randomized execution. Document it. **DOCUMENTED + hint (minors-d 89fb3d2, 9761aa7)**
- m3: chainCandidates is quadratic per execution on repeated trylock/timedlock failures by one thread (the CoRR loop). **Fix before step 13 makes event the default.**

## Gate 21 (agent-a1) minors (review/gate21-a1.md)
- 20 one-line minors are listed in the report; the LLM-usability ones not fixed in A1 (noisy names such as std::__future_base::..._M_run and main::$_3) belong to step E's polish. **Names, lambda numbering and `=user` without -g DOCUMENTED (minors-c e6e6d1b)** (m7 truncated names: **FIXED minors-b 3d2b2c7**; m20 thread-ctor sites: **FIXED c11tester-llvm 06e28cc**)
- Constraint: a plugin with cds_thread_site needs a matching libmodel. Deploy the two together. **FIXED (minors-b README 0b6ba37, documented)**
- Constraint: names depend on the creating thread, so racy creators give different names. The docs must not overclaim.
- An events build slows session window exploration by about 20%.

## Gate 22 (agent-c) minors (review/gate22-c.md)
- 11 minors and 4 constraints are in the report; the LLM-usability ones were sent to the C fix. **m4 FIXED (minors-c e510483); m5 not reproducible; m7 FIXED (d8fec05); m10, m11 FIXED (55a9f53)**
- Process: the reviewer wrote 34 GB under /tmp and filled it. Reviewers must keep bulk output in the scratchpad and watch disk use.

## Gate 23 (agent-a2) minors (review/gate23-a2.md)
- 14 minors in the report; the usability ones were sent to the A2 fix. **m5, m7, m9 FIXED (minors-c 55a9f53)** The author's self-review batch: duplicate hold entries for one thread; replay inherits the cursor's holds; the function-event log misses events when the last action changes without the thread running (and keeps only 16 functions between actions); choices probes go through run_started; serve can nest on a stall at start; small leaks of point definitions in the model heap; store() doesn't match RMWs; JSON "n" applies only to the last atom.
- Possible: a kernel-waiter wake could make a script diverge on replay (found by reading the code; no reproducer). **OPEN (minors-c: no reproducer yet)**
- fork-replay.sh only covers C session tests; extend it to C++.

## Gate 24 (agent-d) minors (review/gate24-d.md)
- 17 minors and 3 constraints in the report. Examples: pairs seen only through rf have no protected/unprotected tag; once the shadow table is full, every later new location is ignored; doc mismatches (default top, threads over 256, plain reads' read_from); a crafted DWARF 4 unit with an empty file table segfaults. **Full shadow: FIXED (minors-c 835112a, `partial`); constraints documented (835112a)**

## Gate 25 (agent-b) minors (review/gate25-b.md)
- 13 minors in the report; the mis-scoping and usability ones were sent to the B fix. m1: an `at=L#K` end point does not count the thread's action pending at the opening, while holds do count it. Make them consistent. **m1 FIXED (minors-a e0e0db3, documented)**

## Gate 26 (agent-e2) minors (review/gate26-e2.md)
- 21 minors in the report; the deep-path, same-name race, leftovers, guide build line, packaging and MCP schema ones were sent to the E2 fix. **m9, m10 FIXED (minors-c f8d0499); m13 FIXED (0e0c34e); m20 FIXED (5d5192b)**
- Process: reviewer kill harnesses must only remove directories they created themselves (gate 26 may have deleted another agent's session dir).

## Gate 27 (agent-e1) minors (review/gate27-e1.md)
- 12 minors in the report. Usability: summaries are long and lead with bookkeeping; heap objects are named by raw address; eN.scr numbers shift after a trace. (heap/condvar names in the trace: **FIXED minors-d 8d6bfe0**)
- Found by gate 27: conflicts-scene.cc and conflicts-reads.c depend on binary layout (suggest ordered pairs by site id). The fix was assigned to E1.

## After gate 26 (merge check)
- The test scripts (persist.py and others) default CDSPASS to /home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so, which is stale (no -cds-func-events). Default to lib-next, or fail with a clear message. **FIXED (minors-b 304a70c)**

## Gate 28 (agent-f) minors (review/gate28-f.md)
- 17 minors in the report. Sent to the F fix: corrupt JSON, regress rewriting without --update, absolute fingerprint paths, steer for at=.
- To decide later: store commands as jobs with budgets, so MCP `map check` doesn't block. **FIXED (minors-c 50f971a)**
- Assessment of A1–F: still missing fix verification as a command, and scheduled switching between randomized execution and windows.

## After gate 28 fixes
- U3 `finish=run` (run all threads to completion after a window execution so end-of-main checks fire) was deferred to its own step (see the F report: TruSt finishing mode, window.cc unfreeze, scripts line).
- Store commands are not jobs and have no per-scene budget. Heap #K shifts with earlier allocations. Left minors: m2, m7–m9, m11, m13, m16. **m7, m8 FIXED (minors-c 16e2cf3); m9 and jobs FIXED (50f971a); m16 FIXED (024b320)**

## Gate 29 (hyb9) minors (review/gate29-hyb9.md)
- m1–m6 (m5 and m6 also occur on lib-next); C1: a TIMEOUT_WAIT resumed in a window diverges on continue, with a clear error.
- Perf (deferred by the user): randomized execution on the timed-lock micro-benchmarks v-lockonly is +2.4 to +3.7% and sleepy +1.5 to +3.5%. msqueue -g is +2.8%.

## Gate 30 (hyb10) minors (review/gate30-hyb10.md)
- P7 destroy/reinit: replaying -g scripts in randomized execution fails on 8 of 9 dr scripts.
- Constraints: a retry loop that counts its timeouts never trips -T (runs until -b); randomized execution scripts replayed under -g fail for condvar and mutex programs (pre-existing).

## Gate 31 (trace-hash) minors and constraints (review/gate31-hash.md)
- C2: the zone raises the minimum ulimit -v from about 655 MB to about 918 MB. C3: MAP_FIXED_NOREPLACE and mmap hints in the zone behave differently. C4: no stability under ulimit -s unlimited. C5: each thread loses 16 KB of stack. (C3-C5 **DOCUMENTED minors-d 89fb3d2**)
- Minors: key tj_done by tid; the 128-library cap; TLS over 14 KB disables padding; the "tool changed" reason can mask a behaviour change; a partly reserved zone counts as complete; lock comments read libmodel+0x. (tj_done named tj_done[cid], key kept: **minors-d 8d6bfe0**; lock comments **FIXED 8d6bfe0**) **"tool changed" wording: storage side FIXED (minors-c b45d761)** ("tool changed": **FIXED minors-b 90a024a**)

## After gate 30 fixes
- set_thread_operand is called unconditionally on randomized execution's notify_one. P7 destroy/reinit replay remains open.

## Gate 32 (hyb11) minors (review/gate32-hyb11.md)
- Stale "release (or stronger)" comments; the CMP_REQUEUE word read is outside the queue lock; `explore` gives an empty bugs list for deadlocks; futex EAGAIN retry loops never terminate in -g.
- Constraints: no spurious futex wakes in -g; REQUEUE is modelled as wake-all (lost wakeups of requeued waiters are missed); the m8 rule depends on libstdc++ 15's layout.

## Gate 33 (replay-fix) minors (review/gate33-replay.md)
- m3: a session reply shows only the first race. **FIXED (minors-c e510483)** m4: following a -g -G script stops at the first race with no -G note. **FIXED (minors-d 9761aa7)** m5: `cut-off` with script version still 1. **FIXED (minors-d 9761aa7 `requires`)** m7: the session race buffer is 128 bytes vs 160.

## Gate 34 (asm-atomics, ti7-asm) minors (review/gate34-ti7-asm.md)
- A setz in a separate asm statement reads clobbered flags with no warning. AsmOpnd::Referenced is unused. ck's mov loads and stores are unmodelled (add a README line). The asm-site note stops after 64 sites. The external-write replay tests use one thread only. (setz: **FIXED c11tester-llvm 6924a09**; ck README line, asm-site note cap: **FIXED minors-b 0b6ba37, 0abdf98**)
- Observation: t08 and t11 spin locks at -O0 stall under -g (asm and builtin alike).

## Gate 35 (hangs-fix) minors (review/gate35-hangs.md)
- strerrordesc_np needs glibc 2.32 or later. at_quick_exit handlers registered before the model starts never run. std::thread threads show "(no source position)" in cut-off reports. Replaying a 7.1M-action script diverges (base can't load it). (strerrordesc_np: **documented, minors-b 0b6ba37**)
- Halide lost_wakeup100 (572k actions) dies of memory exhaustion in a session, base included.
- writer.c-style relaxed spin against an endless writer is about quadratic in randomized execution (old): add to TI-14.
- Constraint: ArangoDB and V8 can't run under ulimit -v 8000000; V8's RPATH points at lib-next.

## Gate 36 (window-finish) minors and constraints (review/gate36-finish.md)
- fin_taken is never reset (harmless).
- C2: with finish=run, `continue K` lands at the execution's end, so there is no switch back to randomized execution at the window end. C3: a window that stalls never runs a finish. C4: a counter-bounded spin is reported too-long, by design.

## Gate 37 (hyb13-noword) minors (review/gate37-hyb13.md)
- m1: `window-oracle.py --threads` fails 9 windows on futex programs. The oracle can't see a wake-up depending on a frozen waker; the window itself is right. Add futex and sem programs to an oracle suite.
- m3: `sem_getvalue` and a failed trywait synchronize, which is stronger than glibc and POSIX. **FIXED (minors-a d94f8ae)**
- m5: stored sem/futex window results come back as "changed" through their blocked, pruned and stalled groups. **FIXED (minors-c b45d761, "tool changed")**

## Gate 38 (scale-ti14) minors (review/gate38-scale.md)
- m1: once a run of more than 64 writes is dropped by the floor, fixed-seed randomized execution changes deterministically (f3023.c: 81 vs 80 buggy executions). `--seed`/`-e N` reproductions from older builds may not repeat, though scripts with rf= do. Fix the "draws are what they were" comment, and note this in the docs. **DOCUMENTED (minors-d 3a8beae, 89fb3d2)**
- m2: after step 13, later reads in a glued step use the floor, so glued scripts from before the merge can pick differently (likewise `end random` tails and steps without rf=). **DOCUMENTED (minors-d 89fb3d2)**
- m3: the certificate answers yes where SCCheck gives up at the default -S, so give-ups and counts can differ from older builds. The check build's `_Exit(98)` should exclude `sc->gaveUp()`. (`_Exit(98)`: **FIXED minors-b 4e8db6f**)
- m4: the floor is off whenever any fence exists in randomized execution (performance only).

## Gate 39 (ti33-symtab) minors (review/gate39-ti33.md)
- Symbol names depend on free heap: the half and quarter thresholds make randomized execution, -g and sessions name huge tables (more than about 95 MB) differently. Decide before the snapshot, and put the entries in their own mapping.
- Uncached demangle: every lookup demangles every symbol (about 1M on ArangoDB), with a 1024-byte buffer where the cache uses 4096. The cache's doubling can briefly need about 3/4 of the free heap.
- The mapping is visible in /proc/self/maps; a module reopened after unloading leaks its old mapping; sym_prepare opens system libraries on every startup; big-symtab.cc adds about 10 s to run.sh.

## Gate 40 (replay-tis) minors (review/gate40-replay-tis.md)
- TI-30: MREMAP now resizes in place only, so growing a big chunk copies it and peak address space is old plus new. Under `ulimit -v 3000000`, a 2-thread × 3M-RMW program is cut off about 2.4% earlier than before.

## Gate 41 (scale-prefix) minors (review/gate41-prefix.md)
- Lazy adoption opens windows that eager adoption refuses (beyond M4).
- `-m` changes randomized execution schedules (pre-existing).
- `ensureFullPrefix` adopts the whole prefix whenever any SC fence exists.
- Explain labels shift under `-m`.
- Randomized execution with SC fences is super-quadratic, the same on lib-next (TI-14 floor off with fences).

## Gate 42 (robust-tis) minors (review/gate42-robust.md)
- pthread_mutex_destroy, timedlock and rwlocks have no allocator check. **FIXED (minors-a 754d311)**
- A program's own mutex wrapper defeats TI-16 for a preloaded allocator.
- TI-8 may leave libgcc's lock held after the jump out (rare, -G only).
- Pre-existing: futex scripts recorded in randomized execution never replay under -g (20/20 diverge, even without requeue). **DOCUMENTED + hint (minors-d 9761aa7, 89fb3d2)**
- Pre-existing: a futex syscall made before the model exists goes to the kernel.

## Batch A (branch minors-a, from next b61bcc2; review/minors-triage.md rows)
- FIXED: rows 47 (9b5c724), 202 (d94f8ae), P1 loss record with 68 and 93 (9731ee6), 67 and 70 (f218c10), 27 (ab6858b),
  33 (8bc344b), 115 (e0e0db3, doc), 31 (b5006f2, 265a26c), 222 (754d311), 103 (6ea3b0d: a stall by design; the
  semaphore's stall reason fixed); docs rows 7, 22-24, 28, 29, 35, 49, 53, 60, 63, 69, 165, 176 (4af9a7c).
- Already fixed on next: row 198 (3205319).  Not reproducible: row 50 (0 hits of the condition, instrumented).
- Left: row 48 (uncertify at adoption: adoption code, scale-spill's territory); row 68 has no regress test (no
  unprivileged way to hide /proc).


## Gate 43 (minors-a) minors and constraints (review/gate43-minors-a.md)
- See the report's 9 one-line minors and 2 design constraints. In particular: sem_getvalue stays a chain RMW, so it always reads the latest count. That is stricter than glibc (it never shows the IRIW outcome glibc allows) and adds prunes. explain's bug text for a deadlock under stops differs from the window's.
- Gate 43 fixes (branch minors-a): M1 c5219bf (+943fe0e), M2 e4feb26, M3 06d4043, M4 74c9b18, M5 and m1 0357acc
  (+59a0808), window-chain-cut counts 90efc80 (d94f8ae's trywait; next merged at 1ea37b9); m7, m8 documented (74c9b18); C1, C2 documented (06d4043).  Left: m2-m5 (stall/deadlock wording and
  outcome naming across replies), m6 (perf), m9 (no action).
- Perf (gate 43, b5006f2): with `--window-at` or a session `at=` stop, every pthread call unwinds natively to find
  its call site: a 1200-pthread-call loop at -x 2000 goes 4.3 s -> 6.5 s and 28 -> 74 MB RSS.  Not cached (a call
  site is known only after the unwind); candidates: stop noting once the window has opened (randomized execution --window-at), or
  the wrappers' return address where it is the program's (TRUST_SITE).
- Perf (gate 43 m6): d94f8ae doubles the pruned executions of semaphore SB litmus tests (sem-sb 2 -> 4; a 4-thread
  getvalue IRIW 52 -> 76).

## Batch B (branch minors-b from next 7ee410a; c11tester-llvm minors-b-pass from llvm21 e0dc773; review/minors-triage.md rows)
- FIXED: rows 13 and 14 (P3: one checked number parser, exit status 1 on every option error, 7178a15; empty script
  e3861c0), 51 (--random-sc in scripts, 6f11631), 17 and 20(f) and 172 (script messages, 90a024a), 18 (`end stop`,
  94f48b1), 57 and 188 (raised-signal address, asm note cap, 0abdf98), 25 (exit status & 0xff, 4ecdf06), 56
  (6e105fe), 207 (TI29_CHECK, 4e8db6f), 2 and 3 (env guard slot, e467b5f), 141 (CDSPASS defaults, 304a70c), 79
  (truncated names, 3d2b2c7), README rows 10, 87, 186, 191 (0b6ba37); pass rows 86 (06e28cc) and 185 (6924a09).
  Also: model_print wrote a cut message's 0 byte, and the usage was cut at 2 KB in three places (7178a15).
- Left: rows 54 (NEST_MAX depth), 55 (window scripts' directory, W's message), 78 and 40 (session.cc, batch C),
  172's storage.py side (batch C), 79's frame cap in `threads` (session.cc), C6's `@dir/f.c:N` (script.cc, batch D: **FIXED minors-d 9761aa7**).

## Batch D (branch minors-d from next acd8fe9, merged next ab0e17f at 7e67a8f; review/minors-triage.md rows)
- FIXED: rows 11 and 19 and 180/181/225 (P2: `expect-bug`, `end stop` recorded, `requires`, divergenceHint(),
  9761aa7; also C6 `@dir/f.c:N` and 20(d)(e)), 12 and 15 (startup cwd, path limits, 6a70861), 16 (spill re-append,
  1fa0328, e87cc18), 21/134/169 (P4 addr_name, 8d6bfe0), 55 (9e82034), 20(g) (a28aad2), 205 (3a8beae), 48 and 32
  (trust.cc, 1890e9a), 132 (was UNKNOWN, 99f8f88); docs rows 5, 20(a)(b)(c)(h)(i), 74, 156, 168, 181, 205, 206, 225,
  55 (89fb3d2). Gate 45: m1 PAD hints (benchmarks 48bfd31), m2/m5/m6 (692203a). persist.py half_close: a real
  server bug (2aec095). session-trace-names.c epoch pin (15549b9).
- Left: row 64 (ctid := cid; no observable effect, so no failing test); C8's second window (abandon allocates via
  addf in a possibly inconsistent mspace); UNKNOWN rows 36 and 220 (trust.cc, kept small), 41, 159, 182 (not in
  batch D's files or not cheap); row 225's futex-specific hint has no regress test; row 169's hash key stays the
  first-use ordinal (hash identity).

## Gate 46 (minors-c) (review/gate46-minors-c.md)
- M1 "tool changed" hid program edits: FIXED (minors-c e34dafc). M2 the scripts cap broke backtracking: FIXED (003ac49).
  m2-m5 FIXED (f78642d).
- Open: m1 verify_bug compares named saved bugs with the raw live message (heap race ids, `&sym` vs ADDR); m6 MCP map
  check returns a job after 60 s (documented); m7 MCP map with session= releases control; m8 some test leaks
  /tmp/c11tester-session-* dirs (predates minors-c).
- choice-check.py fails on condvar.c and spdelay.c (spurious= choices) on lib-next too: predates minors-c.

## Gate 48 (minors-d) (review/gate48-minors-d.md)
- M1 the prefix linearization check's cost: FIXED (minors-d 4269408: only when lazy mo left an SC-relevant pair
  unordered, cap 2000 events, bounded search, else "not checked" in the claim). m1, m2 FIXED (4269408). m4 FIXED
  (c749220; accept_client still drops a closed controller's lines after a waiting one).
- Open: m3 `expect-bug` records the raw bug message (addresses), not bug_ident's name; `#`/tab in messages.
  m5 no test of `end stop` for a replayed window script. C1: with -m no prefix check (writeDone does not track).
- PERF: writeDone adds a hash lookup per write (scale-prefix 10^6 without -m: 2.75 s vs 2.70 s).

## Merge notes (2026-12-12)
- persist.py test_half_close is flaky (1 of 8 on next 43ff06d and on minors-b alike): "a closed client's reply is collected later" sometimes gets the earlier `state` reply, so a command sent just before close may be dropped or its job not become wait's default. Investigate in batch D or with session work. **FIXED (minors-d 2aec095: a real sessionserver bug, a closed client's buffered command was dropped)**

## Gate 47 (TI-34, minmerge)
- m1: window-m-early-thread.c's comment could say the window finds 6 executions without -m too (wording).
- PERF (pre-existing): message-passing programs with a relaxed producer free nothing under `-m 1 -f 1`, even on lib-next (RSS stays ~310 MB); see gate47-ti34.md p2/p4.

## Gate 51 (TI-36/37)
- m1: the TI-36 freed-read shortcut skips await_may_end's own-later-write rule (no current AWAIT loop needs it).
- m2: doc/genmc-mode.md §4.5 should mention reads removed by -m.
- m3 (memory): with step_names set, kept condvars cost ~1.5 KB per init/destroy, not reclaimed by -m (3M cycles -> 5.9 GB). Fix: free kept objects once step_names->prune passes the chain's last action.

- TI-44 (gate 56, inline review): the model's own context runs with the last program thread's PKRU (swap to the model context saves but does not reset it); harmless for write-disable keys (model reads only), would matter for ACCESS_DISABLE on memory the model reads. Possibly reset to model_init_pkru on entry to the model context.

- gate 56 (TI-45) minors: entropy same in every execution of a run (key = seed only; add execution number if replay can know it); open()+read of /dev/urandom not intercepted; fileno() of substituted urandom stream is -1; syscall(SYS_getrandom) ignores bad buffer/flags; getpid/getrandom before model start inside a preloaded allocator init could re-enter (theoretical); /proc/<getpid()> reaches p0's stale entry; glibc inline gettid() returns the real tid. Details: status/review/gate56-ti45.md.

- TI-46 (inline review): program key destructors are now run only by the model (glibc gets NULL dtors), so threads the model does not run (threads in a forked child running natively, any unmodelled real thread) never run program key destructors. Run them in those threads too (e.g. a real-thread exit hook when model_forked_child).
- TI-49: PCSX2 harness binaries were built with the old CDSPass (cds_spin_block); rebuild them with the current pass before trusting -g results (mtgs -g deadlock likely the same).

- gate 58 (pilot-fixes A) minors m1-m6: see status/review/gate58-pilotA.md (frame walk on no-frame-pointer code + sigaltstack; non-atomic cache insert; progress page torn reads; cancel on non-explore jobs is a no-op; TI-53 scan misses dlopen; line-keyed sites merge).

- gate 59 (pilot-b) minors: 9 in status/review/gate59-pilotB.md (bounded_window missing for map sites without a function + silent fallback; in:FUNC demangles every frame per step (perf); 1300-byte bounded_window truncation; template commas in end= list; thread filters test one example name per side; no-init edges; loc_frame mislabels; claim wording).

- gate 60 (TI-54) minors: store-buffering outcome on adjacent atomics inside a merged block is lost (missed, not false; document in check_access_width comment); -g restart zeroes counts, so the discovering execution's bug is not counted (say so in the message); merged blocks keyed by address also apply to later objects at that address; merge write carries every part's sync (hides races, never invents). See status/review/gate60-ti54.md.

- gate 61 (pilot-c) minors: 6 in status/review/gate61-pilotC.md (repeated in:F without held threads refused; in:FUNC replaces names with #; cancel of run_until tries=1 no-op; ...). Also: the symbolizer-overflow fix has no regress test (a compact repro did not trigger the hang; gate61 deep.cc is 310 KB); symbolizer has no wall-clock limit.

- gate 62 (TI-43b) minors: see status/review/gate62-ti43b.md (ticket++ after failed fork; a 2nd SIGINT between handoff and discard is dropped; kill(0,SIGSTOP) also stops the waiting process). M1 fix has no regress test (repro gate62 flk3.c needs pid/lock timing).

- gate 63 (inproc) minors: unwrapped MADV_DONTNEED on a baseline page stays zero; io_uring/AIO in-flight writes at a rewind (raw syscall() is already dirty; inline-asm syscalls are not); an unwrapped same-size replacement of a baseline mapping. N1 (swapped pages) fixed by main via pagemap; no regress test (MADV_PAGEOUT did not swap on this host).

## Gate 65 (codexfix 03c586d; status/review/gate65-codexfix.md)
- m1 (pre-existing): an atomic load records no read epoch, so a plain store after an unordered atomic load is missed under -g (gate65-repros/dr9.cc); randomized execution finds it 300/300.
- m2: `learn = window == NULL` turns off merged-block learning for the whole run whenever a window is configured, not only inside the window; confirm intended.
- Not probed deeply: #36 window revisit and prefix-width logic (read only; covered by regress/window-demo/persist).
