# Tool problems found by benchmark bring-up (to triage)

Bring-up agents do not change the tool; they report problems here (via
their status files) and the coordinator triages them into fix rounds.

| Id | From | Problem | State |
|---|---|---|---|
| TI-1 (FIXED f2725f9/e0dc773) | YugabyteDB T1 | Inline-asm atomics (`lock cmpxchg`, `xchg`, `lock xadd`, `mfence`) are invisible to the model: a load after an asm CAS saw the old value (`scripts/yugabyte/repro/asmcas.c`). Worked around in YB by switching to `__atomic` builtins. | **Design question for the user**: have CDSPass recognize the common x86 asm idioms, or document as a limitation and keep source workarounds. |
| TI-2 (FIXED (verified on YugabyteDB, next a35c72e)) | YugabyteDB T2 | `ThreadSubPoolBase::Shutdown` waits forever for `weak_ptr::expired()`; 49/64 YB workloads never finish an execution. Cause confirmed: the refcount (and `call_once` flags) are written by YB's uninstrumented libc++.so (`__shared_weak_count::lock()`, `once_flag`), so instrumented loads read stale model values. | Re-check 12-12 (existing build, CDSPass 5a65185 + libmodel a35c72e, same set as batch4: -x3, 90 s, 24 GB): **62/64 finish all executions** (was 13/64), 0 C11Tester bugs, 3526 external writes adopted; the note fires on the first one (`base::init_sys_info_flag`, `once_flag.h:128` in uninstrumented libc++). A/B: `TestMultipleEntriesInABatch` 3/3 complete in 2 s; with `--no-external-writes` every execution is cut off as too long (24 GB). TestFsyncDataSize is only slow (3/3 in 124 s with a 600 s cap). The 2 left (`TabletPeerTest.TestLogAnchorsAndGC` 2/3, `TestActiveOperationPreventsLogGC` 1/3 then timeout) are a **program-level, C11-allowed lost wakeup, not a tool fault**: in `PreparerImpl::Submit` the failed CAS on `running_` (preparer.cc:213, acq_rel) reads the submitter's own stale `true` while the worker's `running_.exchange(false)` (:246) then `active_tasks_.load` (:248) reads 0 (store-buffering through RMWs; forbidden on x86, where the locked ops are full fences). The worker exits, main waits forever in `CountDownLatch::Wait`. Found with a session (`run_until step=1500000`, `threads`); logs `benchmarks/logs/ti-recheck/`. TI-6 (C1/C2 segfaults) also no longer occurs (3/3 clean each). |
| TI-3 (FIXED 77abe03) | ArangoDB T4 | Lockfree ping-pong perf test: an execution runs away (grew to ~200 GB, host OOM kills 20:52-21:05 on 12-09) after 4-46 good executions. | Open; needs a reproducer under a memory cap. |
| TI-4 (FIXED (verified on ArangoDB, next a35c72e)) | ArangoDB F1 | ICU `RBBIDataWrapper` refcount assertion in 20/20 executions; natively passes; ICU is compiled natively. Same mixed instrumented/uninstrumented-atomics family as TI-2. | Re-check 12-12 (existing build, CDSPass 5a65185 + libmodel a35c72e): `test_maintenance_commit` and `_consolidation` 3/3 complete, 0 buggy, all gtest pass, 72 external writes per 3 executions (note fires on an `atomic_base.h:501` load). A/B with `--no-external-writes`: 3/3 buggy, the same `fRefCount == 0` assertion. (Before TI-33 was fixed in 603cef6, this needed `C11TESTER_HEAP_MB=2048`) (or `--no-libstdcxx-wait-fence`) because of TI-33; run with `scripts/arangodb/dk-mem` directly since `run.sh` does not pass that variable. |
| TI-5 | ArangoDB T3 | Concurrent runs in one directory mixed output via `./C11FuzzerTmp<pid>`. Capture files are anonymous (O_TMPFILE) since b881e21, so new libmodel builds no longer create that file; model.cc and snapshot.cc still unlink the old name (dead code). | Likely fixed by b881e21; remove the dead unlinks. |
| TI-6 | YugabyteDB C1/C2 | Segfaults in execution 1 in `LongOperationTrackerHelper::Execute` and thread-pool `Worker::Execute`. | Unclassified (program or tool). Not seen on next a35c72e: `TestWaitUntilAllFlushed` and `QuiescentMarker` 3/3 clean each (12-12 TI-2 re-check); likely a TI-2/TI-7 consequence. |
| TI-7 (FIXED f2725f9/e0dc773; FIXED (verified on V8, next a35c72e)) | V8 T4 | Stores by uninstrumented code (V8's generated code, JIT output) are invisible to instrumented atomic loads: the load returns the model's last value, not memory's (`scripts/v8/repro/uninstr/`). Same family as TI-2/TI-4. | Re-check 12-12 (existing build, libmodel a35c72e): `repro/uninstr` loads 2 (memory's value) in 3/3, 1 with `--no-external-writes`. `ConcurrentJsArrayTest.ArrayWithCowElements` (was: run aborts in execution 1) 19/20 complete, 198 external writes, note at `tagged-field-inl.h:120`; with `--no-external-writes` it aborts in execution 1 as before (`Fatal error in v8::ToLocalChecked`). The one buggy execution is a SIGSEGV in `cds_atomic_store32` from `Factory::CodeBuilder::BuildInternal` on a concurrent Maglev compile thread (unclassified, like V8 F3). |
| TI-8 | V8 T5 | SIGSEGV inside libmodel: `process_mutex` → `get_mutex` → `actionlist::actionlist`, 1 execution of wasm `RunThreadedBuildingSync`. | Open; not reduced. |
| TI-9 | DuckStation T3 | rwlock tryrdlock/unlock/trywrlock reported as deadlock on 0adcea7 (`scripts/duckstation/repro/rw_trylock3.c`). | Sent to fix4-prim (round-3 rwlock try-lock finding). |
| TI-10 | ClickHouse T5 | `prctl(PR_SET_NAME)` names were shared across model threads. | Fixed in a54f9da (lib-next updated). |
| TI-11 | ClickHouse T4 | A program that defines its own `pthread_mutex_lock`/`unlock` calling glibc's `__pthread_mutex_lock` bypasses the model; the reproducer `scripts/clickhouse/repro/mutex_interpose.cc` dies with status 139 before the banner. Worked around in ClickHouse (THREAD_FUZZER_WRAP_PTHREAD=0, as its TSan build does). | Open: at least fail with a clear message instead of a crash. |

## TI-12 (FIXED, next 77abe03): fuzzing runs out of memory on a livelock (constraint)
A non-terminating fuzzing execution (an ABBA spinlock livelock, or a loop that keeps writing)
grows its action lists until the 8 GB limit and segfaults (exit 139) instead of reporting.
-g reports the deadlock. Seen in review round 5 (minor 5) and gate 7. Nice-to-have: a clean
"execution too long" cut-off in fuzzing.

## TI-13 (FIXED by external writes, next f2725f9): promise::set_value_at_thread_exit waited on before join (TI-7 family)
libstdc++.so makes the shared state ready with an uninstrumented xchg at thread exit, which the
model never sees: waiting on the future before join gives a false deadlock in both modes.
Review round 6, minor 4 (review6-rt/cx/ate.cc V=0). Candidate for a C++ library interposer.

## TI-14 (FIXED, next 9526322): relaxed RMW path looks quadratic (performance)
Found during hybrid step 1 (2026-12-10): two threads doing 20k relaxed `fetch_add` each take 15 s in fuzzing, both on next 6c88472 and on hyb1-seed. To investigate later (maybe the release-sequence or mo-graph walk).

## TI-15: compare.py MemoryError on large GenMC output
Under `ulimit -v 8000000` with `--timeout 120`, compare.py itself dies reading GenMC's graph output for fib_bench1.c. It should stream the output or cap it.

## TI-16: jemalloc LD_PRELOADed: fuzzing loses output, -g hangs
Found in gate 10b (2026-12-10). It also happens on the pre-hyb1 base, so it is not caused by step 1. Reproducer: status/review/gate10-hyb1.md, Gate 10b.

## TI-17: iris test_lfringbuffer: -x10 segfaults, -g -x3 times out
Found in gate 10b. It also happens on the pre-hyb1 base and with --keep-aslr. Benchmark under gate10b scratch bench/.

## TI-18 (FIXED, next 77abe03): exit() from a non-main thread hangs
Reported by the hybrid step 2 author (2026-12-11). It also happens on next 0287209. Workaround in tests: _exit. Needs a reproducer and a fix: exit should end the execution, as the assert-ends-execution path does.

## TI-19 (FIXED, next 77abe03): closing every fd from 3 up hangs the run
Found in gate 11b (2026-12-11). It also happens on base. Reproducer: scratchpad gate11b/fd/cf3.c variants. Probably closes C11Tester's internal fds (pipes or snapshot channels); the runtime should protect them.

## TI-20 (FIXED, next 77abe03): libmodel calls to memcpy/strlen/strcmp can bind to the program's own definitions
Found by the hybrid step 2 author (2026-12-11). When the program defines memcpy (pass-memcpy-inline.cc), the dynamic linker binds libmodel's calls to it. That gives spurious races and changed hashes. The step-2 recorder avoids these calls; trust.h `PVec::copy_from` and probably more of libmodel still use them. Fix idea: route libmodel's own calls through real_memcpy and friends, or link with -Bsymbolic plus internal aliases.

## TI-21 (FIXED in step 11, next): false deadlocks with C++20 semaphore and latch (m7 is a real libstdc++ 15 bug; m8 is handled by the libstdc++ wait fence)
Found in gate 18 (2026-12-11), present in the baseline:
- (m7) fuzzing: a rare false deadlock with std::counting_semaphore, about 1 in 3000; scratchpad gate18/sem.scr replays it.
- (m8) -g: a deadlock reported for a correct std::latch program (gate18/cxx-*.cc).
Both go through atomic::wait / futex (sysfutex.cc). Step 11 (futex and semaphore) must fix and test them.

## TI-22: rwlock unlock by a non-holder goes unreported while another thread holds the write lock
Gate 18 m9, baseline behaviour. A missed misuse report, not a false bug.

## TI-23: -g never terminates on std::scoped_lock with 2-3 mutexes; timedlock retry loop with a global counter
Gate 20 (both encodings, predates step 8): scoped_lock (try-and-back-off lock ordering) exhausts the model heap at about 12,900 executions; a timedlock retry loop that increments a global defeats the repeated-timeout rule. Needs a bound or a reduction for try-lock back-off loops.

## TI-24 (FIXED, next c10acf4): a -g script with a data race replays in fuzzing without reporting the race
Found in gate 30's follow-up. A -g script whose execution has a race (-g reports it as buggy) replays in fuzzing with the same trace hash, but no race is reported; the execution is "complete". This also happens on a two-thread race program with no locks or condvars. Fuzzing's race detection appears not to fire under script-following. To check: the race detector's sampling or ordering assumptions under ScriptController.

## TI-25 (FIXED, next c10acf4): some -g --prim=event scripts recorded as pruned replay as blocked
Found by the trace-hash agent (2026-12-11); it also happens on lib-next 60699a2. About 10 of 308 recorded scripts of prim-event-cv-timeout fail with "outcome differs: blocked, the script expects pruned", and so do some of cond-timedwait-stale, session-cv-lostwake, session-cv-parked and session-cv-signalled. The failure is reported, not silent. Scratch: hash/cvstab.out.

## TI-26 (FIXED, next c10acf4): a -g --prim=event script cut off by the event bound diverges on replay
trace-hash-churn under -g --prim=event: a script cut by -b diverges at step 9 ("notify_one ... no plain store of that value is a candidate"). Found by the trace-hash agent; it also happens on lib-next.

## TI-27 (FIXED, next 0006ced): -g scripts whose step order disagrees with seq_cst RMW modification order don't replay in fuzzing
Gate 32 P1. l10 diverges on 4 of 24 scripts and d5-sc.c on 8 of 30, the latter also on lib-next. Fix: order the script's steps so each RMW reads the mo-latest write. Not TI-24, 25 or 26.

## TI-28 (FIXED, next 0006ced): session restore or continue after a hold-until-stall state with fuzzing spurious condvar wakes diverges, then shows a buggy execution as "complete"
Gate 32 P2, from step 10 on. A `spurious=N` step does not replay from that state ("thread 2 is not runnable"). The divergence is reported, but the outcome shown afterwards is wrong, which is misleading for an agent.

## TI-29 (FIXED for execution 1 and appends, next 9526322; revisit path maxKeptWrite still slow): -g execution time grows about cubically with events (collect-join)
Found by the replay agent (2026-12-12). For a single -g execution of collect-join, -b 500/1000/2000/4000 took 0.12 s / 0.9 s / 8 s / over 60 s. Scratch: replay/.

## TI-30 (FIXED, next 0006ced): -g and fuzzing trace hashes differ once a non-main thread allocates locks from its glibc arena
Gate 33 diagnosis: the hashes agree through 45008 steps of trace-hash-churn and differ from the point where thread 3 mallocs its first mutex or condvar. Thread 3's glibc per-thread arena is at a different address under -g and under fuzzing (0x7fff64000880 vs 0x7fff98000880); thread 2's is the same. The hash uses program mutex/condvar addresses as they are, so any lock or atomic in a non-main thread's heap can make -g→fuzz hashes differ. This is broader than the documented "per-thread arenas" limit. Fix ideas: make arena placement deterministic across modes (same mmap order), or hash heap addresses by allocation identity (thread, allocation ordinal, offset).

## TI-31 (FIXED, next a35c72e): futex/sem under --prim=event: 12x to 37x slower -g from the queue's internal mutex
Step 11 (gate 32): l11 takes 2.11 s vs 0.18 s (184/680/829 complete/blocked/pruned vs 32/32/63), and q6-wake2 7.0 s vs 0.19 s. The cost is graphs that differ only in the order of the queue's critical sections, plus probes and ghosts. Fix ideas: an atomic fast path (a count RMW, locking only to block or wake), or treating the queue mutex as internal to TruSt's mutex chain.

## TI-32: FUTEX_REQUEUE wakes every waiter (found at gate 37; predates step 13)
`FUTEX_REQUEUE(1,0)` can return 2, and it misses a deadlock that strands waiters. It should wake N waiters and requeue up to M onto the second futex.

## TI-33 (FIXED, next 603cef6): startup out-of-memory in the model heap for a binary with a large .strtab (libstdc++ wait-fence symbol scan; found re-checking TI-4)
With next a35c72e, ArangoDB `arangodbtests` stops before execution 1: "out of memory for the model's non-snapshotted heap (219154593 more bytes)". `startChecker` -> `sym_wait_pool_init` (symbols.cc:695, the TI-21 libstdc++ waiter-pool lookup) -> `load_module` -> `load_table` (symbols.cc:333) `model_malloc`s the whole `.strtab` (209 MB in arangodbtests, plus a 26 MB `.symtab`, then copies every name) into the default 200 MB heap. daf74de ran the same binary. Workarounds: `C11TESTER_HEAP_MB=2048`, or `--no-libstdcxx-wait-fence`. Fix ideas: look the one symbol up without loading the table (mmap the file, or scan `.symtab` streaming and compare names in place), or only scan modules that link libstdc++'s waiter pool. Log: `benchmarks/logs/ti-recheck/arango-heapoom-gdb.txt`.
