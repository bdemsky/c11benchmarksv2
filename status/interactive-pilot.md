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
* **Fuzz + map**: 200 runs, 0 bugs, 0 races. Top atomic pairs: `atomic.h:62/64` (`max_height_`
  relaxed load/CAS), `atomic.h:113` (reader `SeekToFirst` load) vs `:120` (writer CAS),
  `:120`/`:120` (two writers' CAS). All `unprotected`, both orders seen, concurrent: fuzzing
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

* **Existing test** `WSQTest.sanity` (rebuilt TU with func events, container): fuzz 50 runs
  with `-B 20000` (N=512Ki, unreduced: every run `too-long`), 31.8 s; the map found the pairs
  (`:105` pop CAS vs `:128` steal CAS `never-stale`; plain race `:75` push slot write vs `:127`
  steal slot read). **Every window is refused** ("prefix used a location with atomic accesses of
  mixed sizes"), even at the first `pthread_create`: bisected to step 51, bvar static init's
  `std::shared_ptr` release (TI-54). So one harness was written:
  `scripts/brpc/interactive/wsq_window.cc` (WSQ header only, no libbrpc; owner push 1,2 / pop
  x2, two stealers steal once; asserts every value taken exactly once).
* **Fuzz** (harness): 500 runs, 0 bugs, 7 race runs. Map rank 1 = the `:75`/`:127` plain pair,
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
`c11t.fuzz` map names threads differently from sessions), TI-56 (map `func` wrong for a
header function instantiated in a DSO too). See tool-issues.md.

## Time / executions

| Target | step | executions | time |
|---|---|---|---|
| skiplist | fuzz (Debug build / -O1 TU) | 100 / 200 | 3.9 s / ~8 s |
| skiplist | scene (2 writers at CAS) | 1 try | 1.0 s |
| skiplist | window A (2 writers), exhaustive | 3 | <0.1 s |
| skiplist | window B (+ reader), budget 200, not exhaustive | 200 | 125 s |
| WSQ test | fuzz `-B 20000` | 50 (all too-long) | 31.8 s |
| WSQ harness | fuzz | 500 (7 race runs) | ~3 s |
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
