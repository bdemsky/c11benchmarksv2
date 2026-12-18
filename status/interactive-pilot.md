# Interactive model-checking pilot (2026-12-13, lib-next = next b547e94)

An LLM agent used only `wt-next/doc/agent-guide.md` (plus session.md / windows.md) and the Python
API (`PYTHONPATH=wt-next/python`, `import c11t`) on two data structures inside existing c11
builds. Scratch: `/tmp/claude-1000/.../scratchpad/pilot/` (not kept).

## Target 1: RocksDB InlineSkipList (`inlineskiplist_test`, `InlineSkipTest.ConcurrentInsert1`)

Workload: the existing gtest (reduced to 2 rounds x 8 keys): one reader thread (`ReadStep` loop)
and 4 writer pool threads (`ConcurrentWriteStep` -> `InsertConcurrently`), all
`rocksdb:low` `BGThreadWrapper` pool threads.

* **Rebuild needed.** The existing c11 build is Debug (-O0, no `-cds-func-events`): every skiplist
  atomic is a call into `<atomic>`, so its site is `atomic_base.h:494/518/553` (ranked low as
  `system`, empty `func`), `at=inlineskiplist.h:1163` never matches (`at_line: 0`), and
  `enter=/in=` are refused. Recompiled only the test TU (`-O1 -mllvm -cds-func-events=user`,
  linked against the existing c11 `librocksdb.a`; 4 s, scratch only). Sites are then RocksDB's
  `util/atomic.h:113/120` wrapper lines (documented "small wrapper collapses callers"),
  `func` and stacks correct.
* **Randomized execution + map**: 200 runs, 0 bugs, 0 races. Top atomic pairs: `atomic.h:62/64` (`max_height_`
  relaxed load/CAS), `atomic.h:113` (reader `SeekToFirst` load) vs `:120` (writer CAS),
  `:120`/`:120` (two writers' CAS). All `unprotected`, both orders seen, concurrent: randomized execution
  already covered them; nothing `one-order`/`never-stale` in the skiplist.
* **Scene**: `run_until BGThreadWrapper: in=*Insert* & at=atomic.h:120 & BGThreadWrapper: in=*Insert* & at=atomic.h:120 strategy=steer`
  -> met in 1 try (1.0 s): two writers both about to CAS level-0 `next_` of the same predecessor
  (`stack-0x1228`; stack `CasStrong < CASNext < Insert < InsertConcurrently`).
* **Window A** (2 writers, end `return=ConcurrentWriteStep`, reader + main + 2 idle pool threads
  frozen): **exhaustive, 3 executions** (2 complete, 1 pruned), 0 bugs, <0.1 s. Covers: CAS
  winner/loser, loser's `FindSpliceForLevel` retry, upper-level linking.
* **Window B** (+ reader thread, end `return=ReadStep`): **not finished**. Unbounded, it ran 8+ min with no
  progress shown (cancelled by stopping the session, which drops the counts). With `budget=200` it
  took 125 s: 199 complete, 1 pruned, 0 bugs (0.63 s per execution, prefix about 2,000 events).
  NOT exhaustive. The reader's `Seek` plus its scan over the list has too many acquire loads for an
  exhaustive run; a narrower reader end (`return=FindGreaterOrEqual`) would be the next step.
* Classification: no bug, no race. Explain/diff not exercised (nothing buggy).

## Target 2: brpc `bthread::WorkStealingQueue` (Chase-Lev deque)

* **Existing test** `WSQTest.sanity` (rebuilt TU with func events, container): randomized execution 50 runs
  with `-B 20000` (N=512Ki, unreduced: every run `too-long`), 31.8 s; the map found the pairs
  (`:105` pop CAS vs `:128` steal CAS `never-stale`; plain race `:75` push slot write vs `:127`
  steal slot read). **Every window is refused** ("prefix used a location with atomic accesses of
  mixed sizes"), even at the first `pthread_create`: bisected to step 51, bvar static init's
  `std::shared_ptr` release (TI-54). So one harness was written:
  `scripts/brpc/interactive/wsq_window.cc` (WSQ header only, no libbrpc; owner push 1,2 / pop
  x2, two stealers steal once; asserts every value taken exactly once).
* **Randomized execution** (harness): 500 runs, 0 bugs, 7 race runs. Map rank 1 = the `:75`/`:127` plain pair,
  rank 3 = pop CAS `:105` vs steal CAS `:128`.
* **Scene 1**: `run_until main: at=work_stealing_queue.h:105 & stealer: at=work_stealing_queue.h:128`
  (2 tries): owner and a stealer racing for the last element. Window (main + stealer#1, ends
  `return=WorkStealingQueue::pop/steal`): 7 executions (5 complete, 2 pruned), 0 bugs;
  claim "exhaustive modulo prefix-first order (3 candidates rejected)". Drove it by hand:
  `choices` (4 options), `pick 3` (steal CAS first: read 1 wrote 2), `step`, `choices`.
* **Scene 2 / window over everything**: both stealers at `steal` entry (step 5), window
  main+stealer#0+stealer#1 to their ends: **exhaustive, 14,827 executions** (8,109 complete,
  184 buggy, 6,534 pruned), 25.1 s. Bug = data race on the buffer slot.
* **Explain** (`explain w2-250`): stealer#0's plain read of the slot (`:127`) races main's
  `push` write (`:75`); stealer#0's acquire load of `_bottom` (`:123`) read the relaxed store of
  `pop` (`:93`, `_bottom = b-1`), which comes after the push but does not synchronize; "Fix: make
  the store at :93 release". **Diff** `w2-250 w2-251`: the only differing read is that `_bottom`
  load: 2 from pop's relaxed store (racy) vs 1, the initial value (clean).
* **Classification: C11-only race (benign on x86).** Under C++11-17 the relaxed store at :93
  follows the release store at :76 in the same thread, so it was in :76's release sequence and the
  acquire load would synchronize; C++20/RC11 (the model) dropped same-thread stores from release
  sequences. On x86-TSO it cannot misbehave; on ARM a relaxed `str` after `stlr` may become visible
  first, so a stale slot read whose CAS then succeeds is conceivable (not shown; would need a
  hardware litmus). Same race as `explain race` on the real test (push wrap-around variant).
* CLI `-g` on the harness stops at the first bug (135 executions); session `explore` does not.

## Usability findings (one line each: problem -> suggested fix)

1. Debug/-O0 builds put every `std::atomic` action at `atomic_base.h:N` (map ranks them `system`, `at=` on the caller line never matches) -> attribute sites to the first non-system frame by return address (as done for pthread calls), or warn at session start "N% of atomic sites are in <atomic>: rebuild -O1".
2. Existing benchmark builds lack `-cds-func-events`, so `enter=/in=/return=` and stacks are refused -> agent-guide: a "rebuild one TU" recipe (recompile the test TU with the plugin flag and relink against the existing instrumented lib; took 1-4 s here).
3. Conflict map has no `kind` filter (atomic vs plain) and no way to exclude `main`/constructor pairs; 213 of 268 pairs were plain init/ctor pairs -> add `kind=atomic`, `threads=` filters.
4. `suggest` scene for a CAS/CAS pair: the hold of the first thread is not part of `run_until`, so `reached:true` comes back with that hold still `held:false` -> emit a two-part scene (`A: at=X & B: at=Y`).
5. `suggest` windows have no `end=`: for pool/loop threads the window would run forever -> propose `end=return=<func of the site>` when func events exist.
6. Same thread query twice in a scene (`BGThreadWrapper: P & BGThreadWrapper: P`) works (each part takes a different thread) but is undocumented; the JSON scene form cannot express it (dict keys) -> document; allow a list form.
7. Pool threads are named after the library's `std::thread` constructor site (`BGThreadWrapper@std::thread::thread+0x69#K`), and which pool thread becomes reader/writer varies per execution -> allow a thread query by "current function on stack" (e.g. `in:ReadStep`) or alias by first user function.
8. A long `explore` shows no progress (`status` gives only seconds); stopping the session to cancel loses all counts -> add executions-so-far to `status`/`job`, and a `cancel` that returns the partial result (non-exhaustive).
9. Window refusal "atomic accesses of mixed sizes" names neither the location nor the step -> name both (I bisected 20 sessions' worth of `step N; window` to find step 51 / `shared_ptr_base.h:336`).
10. Window claim "not exhaustive (exhaustive modulo prefix-first order ...)" reads as failure; it starts with "not exhaustive" -> lead with "exhaustive relative to the prefix" and keep the detail.
11. `outcomes match=buggy` (text, with `=`) is refused with a usage line that omits `match`, while `outcomes match buggy` and Python `outcomes(match=)` work -> accept `match=`, list it in usage.
12. `explain` / map lines print `@ bthread_work_stealing_queue_unittes` (binary name cut by one char) -> fix the truncation.
13. CLI `-g` stops at the first bug, session `explore` counts all bugs (184): two semantics for "exhaustive" -> say so in agent-guide's explore section.
14. Sessions for programs that only run in a container: `c11t.start` in `docker exec` needs `C11T_HOME` (HOME not writable) and a long-lived container -> document a container recipe (`docker run -d ... sleep`, `docker exec`, `C11T_HOME=/tmp/...`).
15. Stack locations are named `stack-0x1228` with no owning thread/frame -> name the frame (`T1:RunConcurrentInsert:state+0x...`).

## Tool bugs filed

TI-51 (`diff` JSON truncated -> invalid JSON), TI-52 (`scene save` crash in anchor parser),
TI-53 (func-event points refused at step 0 when the first action is in a TU without func
events), TI-54 (windows refused after any `std::shared_ptr` release), TI-55 (one-shot
`c11t.run_random` map names threads differently from sessions), TI-56 (map `func` wrong for a
header function instantiated in a DSO too). See tool-issues.md.

## Time / executions

| Target | step | executions | time |
|---|---|---|---|
| skiplist | randomized execution (Debug build / -O1 TU) | 100 / 200 | 3.9 s / ~8 s |
| skiplist | scene (2 writers at CAS) | 1 try | 1.0 s |
| skiplist | window A (2 writers), exhaustive | 3 | <0.1 s |
| skiplist | window B (+ reader), budget 200, not exhaustive | 200 | 125 s |
| WSQ test | randomized execution `-B 20000` | 50 (all too-long) | 31.8 s |
| WSQ harness | randomized execution | 500 (7 race runs) | ~3 s |
| WSQ harness | window pop/steal | 7 | <0.1 s |
| WSQ harness | window all threads, exhaustive | 14,827 (184 buggy) | 25.1 s |

### Classification note (main, 2026-12-13)
The WorkStealingQueue slot race is a C++20-model race only. Under C++11–17, pop's relaxed store to `_bottom` by the owner thread is in the release sequence headed by push's earlier release store to `_bottom` (the same-thread rule), so the stealer's acquire load synchronises with push and there is no race. C++20 (P0982) removed that rule, and C11Tester checks the C++20/RC11 model. Fix for C++20: make pop's store to `_bottom` a release. No hardware impact is expected.

### Batch B (c11tester branch pilot-b, from next 9a87dc5; not merged)
Fixed in the client, the server's replies or the docs:
* #2 agent-guide recipe "Rebuild one file with -O1 and function events".
* #3 `conflicts`/`suggest` filters `thread=`, `not-thread=`, `kind=atomic|plain`, `no-init` (constructors, static initializers); Python `thread`, `not_thread`, `kind`, `no_init`.
* #4 `suggest`'s scene is one two-part `run_until A: at=X & B: at=Y` (both held), then the window (no separate `hold`).
* #5 `suggest` gives `bounded_window` (`end=T:return=FUNC` per thread) when function events name both sites' functions; `run_suggestion(sug, bounded=True)`.
* #6 repeated thread queries documented; JSON scenes take a list (`[["writer","at=.."],{"thread":"writer","point":"at=.."}]`), Python `run_until([(T, P), (T, P)])`.
* #7 thread query `in:FUNC` (FUNC on the thread's stack now; checked at each step in scenes).
* #10 a window exhausted with only the prefix's SC-order cut claims "exhaustive relative to the prefix: every execution that keeps the prefix's SC order first (...)" (`exhaustive` stays false).
* #11 `outcomes match=TEXT` accepted, in the usage line and help.
* #12 trace/explain site texts were cut at 64 bytes (`hdr.h:N @ caller.cc:M`): now 160.
* #13, #14 agent-guide: the two meanings of exhaustive (`-g` stops at the first bug, `explore` counts all); a container recipe (`docker run -d ... sleep infinity`, `docker exec` with one writable `C11T_HOME`).
* #15 a next action on a local has `loc_frame` ("a local of runner in main's stack") in state/threads/choices/scene replies (function events needed; the frame from the threads' current frames).
* Batch A's `cancel` and progress documented (session.md, agent-guide).
Not done (architectural): TI-54, TI-56 (see tool-issues). #15 names the frame's function and thread, not a frame-relative offset (`stack-0xN` stays the script name, scripts depend on it).

## Round 2 (2026-12-13, lib-next = next e661f95, docs wt-next)

Same setup: an agent working only from agent-guide.md (+ session.md), the Python API, inside a long-lived
`c11bench` container (`docker run -d ... sleep infinity` + `docker exec -e C11T_HOME=/tmp/...`, the guide's
container recipe; worked first time). Builds used the guide's "rebuild one file" recipe (wsq test TU 0.8 s;
RocksDB `db/write_thread.cc` -O1 + func events, its .o put before `librocksdb.a` on the build's own link line, 2.2 s).
Scratch: `scratchpad/pilot2/` (binaries deleted).

### Target 1: brpc `WSQTest.sanity`, unmodified (8 stealers, pusher, popper, N=512Ki)
* Randomized execution 30 runs (`-B 20000`), 19 s, 0 bugs. `conflicts kind=atomic no_init`: 22 of 86 pairs; rank 1 =
  pop CAS `:105` vs steal CAS `:128` (`never-stale`). `suggest 1` gave the two-part scene; met in 1 try, 0.1 s.
  **Windows now open** on the unmodified test (TI-54 fixed; prefix 1,553 events).
* Window pop+stealer#5 (ends `return=WorkStealingQueue::pop/steal`): 19 executions (13 complete, 6 pruned),
  0 bugs, 1.5 s, "exhaustive relative to the prefix" (12 SC candidates rejected).
* + a second stealer: 62 executions (36 complete), 0 bugs, 5.6 s, same claim.
* + the pusher: my first ends (pop `return=pop`) stalled all 36 completions; `outcomes match stalled` said
  exactly why (pusher waits for the test's mutex held by pop, stopped at its end). End pop at the
  `g_stop` load after unlock (`at=..._unittest.cpp:74`), pusher `return=push`: **703 executions (492 complete,
  211 pruned), 0 bugs, 69.9 s, exhaustive relative to the prefix.**
* + a third stealer (5 threads): ran 60 s with live progress (557 then 644 ran), `cancel` -> partial
  result 760 executions (465 complete), `cancelled: true`, not exhaustive.
* No bug. (Round 1's slot race needs push wrap-around after a pop's relaxed `_bottom` store; not in these
  windows. It stays the C++20-only race classified in round 1.)

### Target 2: RocksDB `WriteThread` group commit (`DBWriteTest.WriteThreadWaitNanosCounter/0`)
Chosen over Tracy SPSC (no concurrent test) and Mooncake (OffsetAllocator test is single-threaded,
BucketIdGenerator is one relaxed fetch_add). The test makes main the batch leader and a second writer a
follower, sync points forcing the follower to block before the leader exits.
* Randomized execution 10 runs, 5.2 s, 0 bugs. Map rank 1: `write_thread.cc:47` (follower's CAS to `STATE_LOCKED_WAITING`
  in `BlockingAwaitState`) vs `:214` (`SetState`'s acquire load), `one-order` (10/0).
* `suggest`'s scene (`T#31: at=:47 & main: at=:214`) failed after 100 tries, 334 s: main is held at
  the first `SetState` (DB open), so the follower is never created; the hint blamed missing debug info (TI-59).
* Hand scene with the new filters: `run_until in:rocksdb::WriteThread::BlockingAwaitState: at=write_thread.cc:47
  & main: in=rocksdb::WriteThread::ExitAsBatchGroupLeader & at=write_thread.cc:214 tries=20 strategy=steer`:
  met in 2.0 s, both at the same `Writer::state` byte (prefix 33,489 events).
* Window follower+main (ends `return=JoinBatchGroup` / `return=ExitAsBatchGroupLeader`):
  **exhaustive, 12 executions (5 complete, 7 pruned), 0 bugs, 0.1 s**: the CAS-vs-SetState race in both
  orders (the mutex/condvar path and the failed-CAS path). With `finish=run`: 48.7 s, finish 1 complete,
  4 pruned, 0 bugs (the end-of-test `ASSERT_GT(write_thread_wait_nanos)` ran once).
* No bug. The one-order of the pair is the test's sync-point protocol, not a missed schedule.

### Target 3 (skiplist re-run): skipped for budget; cancel and progress were exercised on target 1 instead.

### Round 1 findings, rechecked
| # | status |
|---|---|
| 1 atomic sites at `atomic_base.h` (-O0) | fixed for -O1 rebuilds (sites name `work_stealing_queue.h:105`, `write_thread.cc:47` through inlining); -O0 builds not retested |
| 2 rebuild-one-TU recipe | fixed (used twice, worked as written) |
| 3 map filters | fixed (`kind`, `no_init`, `in:`); but `file=write_thread` matches 0, `file=write_thread.cc` 29 |
| 4 two-part scene | fixed |
| 5 `bounded_window` | partly: never offered here, since the map's `func` is empty for one side (TI-56) |
| 6 repeated thread queries | documented (not needed) |
| 7 `in:FUNC` thread query | fixed; it made target 2's scene work |
| 8 progress / cancel | fixed for `explore` (live `ran`, partial result); `run_until` still has neither (TI-57) |
| 9 mixed-size refusal | gone (TI-54 fixed) |
| 10 claim wording | fixed |
| 11 `outcomes match=` | fixed (`match='stalled'` used) |
| 12 name truncation | fixed |
| 13 two exhaustives | documented |
| 14 container recipe | fixed (worked as written) |
| 15 local's frame | fixed (`loc_frame` "a local of WSQTest_sanity_Test::TestBody in main's stack") |

### New friction (problem -> suggested fix)
1. `suggest` holds a thread at the first time it reaches a line (`main: at=write_thread.cc:214` = DB open's `SetState`) -> add `in=<func of the site's first non-init caller>` to each part.
2. `file=` is an exact base name (`write_thread` matches nothing) -> match a substring or a stem, or say "0 matched; did you mean write_thread.cc".
3. After a refused `window`, `explore` re-reports the previous window's result (TI-60) -> refuse "no window".
4. A window whose ends stop a thread holding a lock stalls every execution; only `outcomes` explains it -> put the stall reason in the explore reply when stalled > 0, and document "end after the unlock".
5. `finish=run` reports `pruned: 4` of 5 finishes with no reason -> say why a finish was pruned.
6. `kind=atomic no_init` still lists `?`-site pairs inside `main` (`? env_posix.cc:512`, `ordered`) -> drop same-thread `ordered` init pairs, name `?` sites.
7. Thread names for pool or `std::thread` threads are `main/thread@std::thread::thread+0x61#31` (#31 = the 31st thread from that site) -> in `suggest`, use `in:` with the site's function instead of the ordinal.
8. The cancel note's "other commands finish" is easy to miss: `cancelling: true` comes back for a `run_until` it does not stop (TI-57).

### Tool bugs filed
TI-57 (`cancel` accepts a `run_until` and says cancelling, but it runs all its tries), TI-58 (`cancel` refused
for read-only clients although the guide says "any client"), TI-59 (the failed-scene hint blames missing
debug information when the thread was never created), TI-60 (`explore` after a refused `window` returns the
previous window's result). See tool-issues.md.

### Round-2 fixes (c11tester branch pilot-c 4ee8d48, on next e661f95; not merged)
TI-56..60 fixed (tool-issues.md). Friction: 1 suggest's points are `in=CALLER & at=LINE` (the function the site
ran in at its first cross-thread access, its caller if that is the site's own function); 2 `file=` matches any part
of the base name, `did_you_mean` on no match; 3 the explore reply has `stall`, `stall_needs`, `stall_hint` (end
after the unlock); 4 `finish.pruned_why` and the claim give a pruned finish's reason; 5 `no-init` drops one thread's
own never-concurrent pairs, `?` sites are keyed by code address (named by line); 6 creation-named threads are
`in:FUNC` in suggest (window threads=/end= take a repeated query as the held threads in turn); 8 = TI-57.
Round 1: #5 bounded_window offered whenever both sides have a function (map func or frames); #1 -O0 checked on a
small always_inline test (site inl.cc:5 in `bump`, suggestion met). Tests: persist.py test_pilot_c. run.sh
1898/2 (preload-allocator-reuse, stop-run-grace: timing, pass rerun alone), fork-replay 58/0, persist,
describe-sync, e2e-agent, mcp-client, scene-store, store-verdicts ok. Not re-run on brpc/RocksDB.

### Time / executions
| Target | step | executions | time |
|---|---|---|---|
| WSQ test | randomized execution `-B 20000` | 30 | 19 s |
| WSQ test | scene (suggest 1) | 1 try | 0.1 s |
| WSQ test | window pop+steal / +stealer / +pusher (exhaustive rel. prefix) | 19 / 62 / 703 | 1.5 / 5.6 / 69.9 s |
| WSQ test | 5-thread window, cancelled | 760 (partial) | 80 s |
| WriteThread | randomized execution | 10 | 5.2 s |
| WriteThread | suggested scene (not met) | 100 tries | 334 s |
| WriteThread | hand scene (`in:`) | 1 search | 2.0 s |
| WriteThread | window leader/follower, exhaustive | 12 | 0.1 s |
| WriteThread | same + `finish=run` | 12 | 48.7 s |

### Classification policy (user, 2026-12-14)
C11Tester reports against C++20 only. The WorkStealingQueue slot race is a real bug in brpc with respect to C++20, not "C++20-only/benign". Fix: make pop's store to `_bottom` a release.
