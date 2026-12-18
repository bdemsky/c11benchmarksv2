# Gate 27: E1 review (trace, explain, diff)

Branch agent-e1 in wt-e1, `git diff c6166a4..agent-e1` (head 245469c). This is the only review this diff gets.

## Verdict

**Not ready.** The plumbing works: traces are deterministic, the cursor is not disturbed, no processes are leaked, and randomized execution and `-g` are unchanged. The author's five explanations are all correct.

However, `explain` states false causes with confidence in four classes of program that are common in real lock-free code:
- plain-initialised or reused memory;
- C++ objects built by constructors;
- adjacent globals;
- use-after-free.

In two of these the false sentence also pushes the real cause out of the summary. Trace building is also quadratic: 43 s for 100k events and 210 s for 200k, so a 1M-event trace would take about 90 minutes and blocks the session.

Six majors (M1 to M6) are below, each with a reproducer. Every reproducer was found with `random 1000 stop`, `explain bug format=text` and `trace bug format=text` at seed 1, epoch 1000000000000:1000000000000, with the lib-next plugin. The sources are inlined below and are also in scratchpad/gate27/m/.

## Test results (all runs finished; none of my processes are left)

| check | result |
|---|---|
| `test/regress/run.sh`, full, on E1 (CDSPASS=lib-next) | **986/987**. Only conflicts-scene.cc fails (constraint C1). |
| `test/regress/run.sh`, full, on next c6166a4 (wt-next), run at the same time | **977/978**. Here conflicts-scene.cc **passed**, and session-scene-ht.cc failed (a flake, not E1's). |
| `test/hybrid/fork-replay.sh` | **33/33** |
| Randomized execution schedules, E1 lib vs c6166a4 lib, same binaries: `--record` with `-x 300 --seed 7`, fixed epoch. Binaries: ms-queue, chase-lev, barrier, twophase, hashtable. | **Byte-identical** records and output |
| `-g`, same five binaries | **Identical** output, apart from libmodel paths in backtraces |
| Randomized execution throughput (`-x 3000`, 3 interleaved reps): msq / ht / barrier | 3.87 s vs 3.87 s, 4.05 vs 3.96, 3.54 vs 3.49. The ht runs ranged 3.79 to 4.47 s on each lib, so the differences are noise. Within 3%. |
| Cursor invariance. twophase session (step, window, explore, continue, randomized execution, step, restore, choices) with 5 trace/explain/diff commands after every command, against the same session without them. Run with default keep, `--keep-states=0`, `--keep-states=1` and `--window-replay`. | Every non-trace reply is identical (60 trace replies), apart from eN.scr numbers (minor m5) |
| Leaks: 120 trace/explain/diff commands in one session | At most 3 processes at any time (session, keeper, trace child); 0 afterwards |
| 100k-event execution (2 threads × 25k load+store) | Paged correctly (`"more":{"from":3,"remaining":100009}`). explain gives a correct summary. Each trace or explain takes **43 s**, each diff **160 s** (M5). |
| 200k events | One `trace max=1` took **210 s** (M5) |
| Python: `c11session.explain(prog, scr)`, `s.trace/explain`, window `Bug.explain()/.trace()` | Work |

## The author's five explanations, re-traced

I re-ran test/regress/session-trace-* and read each full `trace` against the execution's script (`rf=` steps and labels).

1. **hashtable (randomized execution bug).** True. [2.8] publishes &m+0x138 (big). Nothing writes m+0x158 (big keys[7]) before [5.3]. In the window case (w1-2), [2.44] stored 7 before [5.3], so "stale" is also true there.
2. **twophase.** True. [3.3], [3.5], [3.7] and [3.9] read 0 after [2.3], [2.5], [2.7] and [2.9]. [5.2] read [4.3] (relaxed, relaxed). [4.2] does not happen before [5.3].
3. **CDSChecker barrier race.** True. B#1's rmw [4.3] came before A's [2.3] in the nwait chain, so B#1 never synchronized with A. B#2's [5.3] synchronized with A, and its relaxed step_ rmw [5.5] then publishes nothing. The read [4.4] still synchronizes with main's [1.3] through the release sequence (correctly not called synchronization with B#2).
4. **ABBA.** True.
5. **msqueue-bug.** True. [4.11] read 0 after [3.3]. [4.9] (acquire) read relaxed CAS [3.8]. Nothing from producer@98 happens before [4.11].

## My programs (10 bugs plus 4 controls) and what explain says

| # | program | explain |
|---|---|---|
| m1 | missed release (relaxed flag, acquire load) | correct and complete |
| m2 | store buffering with rel/acq (needs seq_cst) | correct. Both stale reads are named. It does not say that only seq_cst forbids this outcome (usability). |
| m3 | use-after-free through a relaxed pointer | **false** (M4) |
| m4 | lost update (load, then store) | true but **misses the cause** (M6) |
| m5 | condvar lost wakeup | true ("no cycle"), but misses that notify [3.3] came before wait [2.4], and misses the stale read of `ready` (M6) |
| m6 | 3-thread lock cycle | correct and complete |
| m7 | race through a relaxed RMW that continues a release sequence; the RMW thread itself touches data | correct |
| m8 | check reads a plain var written by a thread that read stale | correct and complete |
| m9 | memset reinit of an atomic, then an atomic read | **false** (M1) |
| m10 | C++ `new Node(5)` (plain constructor store), published with release | **false** (M2) |
| m11 | pointer to global a_obj, then a read of the neighbouring b_flag | **false** (M3) |
| m12b | release sequence continued by a relaxed RMW; t3 acquires from the RMW | **false "without synchronizing"** (M6b) |
| m13 | release sequence broken by a relaxed store | true but gives no reason |
| m14 | release fence on the writer, missing acquire fence on the reader | true; wording issue (minor) |

## Majors

### M1. A read of a plain store is called "the initial value" and "stale"

Reproducer m9:

```c
struct slot { atomic_int v; int pad; }; static struct slot s; static atomic_int go;
void *prod(void *a){ atomic_store_explicit(&s.v,1,memory_order_relaxed);
  memset(&s,0,sizeof s);                       /* pool reuse: plain reinit */
  atomic_store_explicit(&go,1,memory_order_release); return 0; }
void *cons(void *a){ if (atomic_load_explicit(&go,memory_order_acquire)) {
  int v = atomic_load_explicit(&s.v,memory_order_relaxed); assert(v == 1); } return 0; }
```

explain says: "cons#0's load at m9-reinit.c:19 [3.3] read 0 (**the initial value of s**), **a stale value: prod#0 had already stored 1 there** (store at m9-reinit.c:12 [2.2])."

Both claims are false. The 0 came from the memset, which happens after [2.2] and happens before the read (through go). It is the only value the read may return.

The trace contradicts itself: `<- a plain store by prod#0 (after [2.2])  STALE: [2.2] prod#0 stored 1 before`.

Cause, in trace.cc `build()`:

```c
bool later = v.rf == -2 ? true : mo->checkReachable(rf, w.a);
```

Any atomic write that comes earlier in the execution makes a plain-sourced read stale. `read_sentence` then prints "(the initial value of %s)" whenever `v.rf < 0`, without asking `plain_from`. The suggested fix is to compare against the NONATOMIC_WRITE's sequence number: stale only if w's seq is later than rfa's seq, and "initial" only if rfa's seq is 0.

An agent given this explanation would "fix" the pool's memory ordering, which is not the bug. Pool reuse and memset reinit are routine in lock-free code.

### M2. "Published the pointer before the memory was written" when a constructor wrote it

Reproducer m10:

```c++
struct Node { std::atomic<int> v; Node(int x) : v(x) {} };
std::atomic<Node*> head{nullptr}; std::atomic<int> cnt{0};
void prod(){ Node *n = new Node(5); head.store(n, std::memory_order_release); cnt.store(1, std::memory_order_relaxed); }
void cons(){ int c = cnt.load(std::memory_order_relaxed); Node *n = head.load(std::memory_order_acquire);
  if (n) { int v = n->v.load(std::memory_order_relaxed); assert(!(v == 5 && c == 0)); } }
```

explain says: "cons#0's load at m10-ctor.cc:19 [3.4] read 5, **the initial value of 0x7fffbc000880**, through the pointer its load at m10-ctor.cc:17 [3.3] had read (+0x0), written by prod#0's store at m10-ctor.cc:12 [2.2]: **no thread had stored to 0x7fffbc000880 yet, so prod#0 published the pointer before the memory it points to was written**."

This is false. The constructor stored 5 before the release publish, and the trace itself says `<- a plain store by prod#0 (after [2.1])`.

The real cause is the stale `cnt` read [3.2] (`STALE: [2.3]`). It is **not in the summary or the slice**, because it comes before the failing thread's last synchronization ([3.3]). The false sentence is the only explanation given.

Cause: the dep branch of `read_sentence` treats `rf == -2` as "initial", and its `any` check counts only atomic writes. std::atomic constructors, atomic_init on plain memory and every plain initialisation of a node are NONATOMIC_WRITEs, so this fires on almost every C++ queue or list whose node is built and then published.

### M3. Any earlier pointer within 4096 bytes "is read through"

Reproducer m11:

```c
static atomic_int a_obj; atomic_int b_flag; static _Atomic(atomic_int*) ptr;
void *w(void*x){ atomic_store_explicit(&ptr,&a_obj,memory_order_release); return 0; }
void *r(void*x){ atomic_int *p = atomic_load_explicit(&ptr,memory_order_acquire);
  if (p) { int b = atomic_load_explicit(&b_flag,memory_order_relaxed); assert(b == 1); } return 0; }
```

Nobody ever sets b_flag. explain says: "r#0's load ... [3.3] read 0, the initial value of b_flag, **through the pointer its load at m11-adjacent.c:14 [3.2] had read (+0x4)** ...: **w#0 published the pointer before the memory it points to was written**."

b_flag is not reached through ptr. Cause: the `dep` heuristic in `build()` (`loc >= p && loc < p + 4096`) uses an earlier read's value as a base pointer and ignores what was actually dereferenced. Neighbouring globals, and fields of a different object in the same page, set it off.

Possible fixes:
- require that the pass-instrumented address derive from the value, if the pass can report it;
- at least require that the pointer's target object (a symbol, or a malloc block) contains loc;
- otherwise hedge the wording ("possibly through").

### M4. Use-after-free: freed memory's writes vanish and explain invents a cause

Reproducer m3:

```c
struct node { atomic_int v; }; static _Atomic(struct node*) gp;
void *owner(void*a){ struct node *n = malloc(sizeof *n);
  atomic_store_explicit(&n->v,1,memory_order_relaxed);   atomic_store_explicit(&gp,n,memory_order_release);
  atomic_store_explicit(&gp,(struct node*)0,memory_order_relaxed);
  atomic_store_explicit(&n->v,0,memory_order_relaxed);   free(n); return 0; }
void *reader(void*a){ struct node *q = atomic_load_explicit(&gp,memory_order_relaxed);
  if (q) { int v = atomic_load_explicit(&q->v,memory_order_relaxed); assert(v == 1); } return 0; }
```

The trace shows the two stores to `n->v` as `[2.2] owner#0: action  m3-uaf.c:12` and `[2.5] owner#0: action  m3-uaf.c:15`, with no location and no value. It also shows a phantom `[0.1] : action`. The script for the same run says `store relaxed 0x7fffbc000880 wrote 1`.

explain says: "reader#0's load at m3-uaf.c:22 [3.3] read 0xfffbc000, **the initial value** of 0x7fffbc000880 ...: **no thread had stored to 0x7fffbc000880 yet, so owner#0 published the pointer before the memory it points to was written**."

All of that is false. The value is allocator garbage read after `free`. free is not mentioned. The first sentence (the stale `gp` read) is true.

Cause: `forget_location()` (on free) and `collectActions` (`-f`) call `set_free()`, which rewrites the ModelAction's type to READY_FREE. `build()` reads the actions after the execution has ended, so `is_write_ev` and `op_name` no longer see them as stores.

Fixes:
- record the type, location and value in `trace_action` (ActRec) when the action happens, and build from the record;
- record frees (ATOMIC_NOP or a pseudo-event) so explain can say "read after free at :16".

The same loss applies to any trace of a run with `--freqfree`.

### M5. Trace building is quadratic, and a long execution blocks the session for minutes to hours

- 100k events: trace 43 s, explain 43 s, diff 160 s.
- 200k events: one `trace max=1` took 210 s.

Extrapolated, 1M events would take about 90 minutes, with no way to cancel. Paging does not help, because the whole execution is built before the first page.

Cause: the staleness loop in `build()` walks back to event 0 for every read that is not stale. It skips other locations and stops only when it finds a later write, which a fresh read never has. Other loops are linear per marked event and also scan the whole trace: `writer_context`'s inner loop over `T->n`, the dep loop (bounded at 16), `plain_flow`'s backward scan over `plains`, and `ev_at_clock`.

Fix: a per-location index of writes (by sequence number) gives O(log n) per read. Also add a time or event budget that refuses cleanly ("execution too long: N events; use around= or threads=") instead of blocking.

The design's §9 target (seconds for a bug trace) is met only for short executions. Real benchmark executions (ms-queue at 300 ops, or the application suites) easily reach 10^5 to 10^6 events.

### M6. Explanations that miss the cause, and one false happens-before claim

These are not false sentences except M6b, but in each case an agent would be sent the wrong way. Grouped as one major with sub-items. M6b on its own is a false happens-before claim.

- **M6a, lost update (m4).** Two threads each run `v = load(c); store(c, v+1)`, and main asserts c == 2. The summary is only "main's load at m4-lostupd.c:16 [1.6] read 1 from inc@14#0's store at m4-lostupd.c:8 [3.3]." The slice omits [3.2] (`load relaxed c -> 0 ... STALE: [2.3] inc@13#0 stored 1 before`), which is the whole bug. `explain_assert` follows the reads of the failing thread since its last synchronization, but not the reads of the writer it read. For the read that fed the check, it should also take the writer's reads of the same location before that write (a read-modify-write pair).
- **M6b, false "without synchronizing" (m12b).** t1 does a release store. t2 continues the release sequence with a relaxed fetch_add. t3's acquire load reads t2's RMW. explain says "t3#0's load at m12b.c:11 [4.3] read 2 from t2#0's rmw at m12b.c:9 [3.3] **(without synchronizing)**", while its own slice line shows `sync([2.2] t1#0 by rf)`. The read did synchronize, through the release sequence. `read_sentence` asks only whether the writer's own thread is in `v.sync`. It should report the sync with the release-sequence head.
- **M6c, lost wakeup (m5).** "no cycle: main waits (join) for waiter#0; waiter#0 waits (condvar 0x7fffd2afad98)", followed by the generic "a condition variable no one will signal". In fact signaller's `notify_one` [3.3] ran before the wait [2.4], and waiter's check of `ready` [2.3] read stale 0. Neither is in the slice. For a condvar wait, the slice should list earlier notifies on that condvar, and the waiter's reads since its lock.

## Minors

- m1: The thread-exit store is shown as a program event at a libc site: `store release tj_done+0x8 := 1  nptl_deallocate_tsd.c:73`, where the script says "at thread finish". It appears in every trace.
- m2: Some sites are line 0 (`msqueue-bug.c:0` for the tail CAS at :39). These should fall back to the symbolizer or the call site.
- m3: Condvars and heap objects are not named (`condvar 0x7fffd2afad98`, `0x55555556c028`). Mutexes are named; condvars should be too. Heap objects could be named `heap#k+off` or by their malloc site.
- m4: A read is flagged stale when the missed write stored the same value (`read 0 ... STALE: [2.4] stored 0 before`, msqueue [3.18]).
- m5: trace, explain and diff consume execution numbers, so later `eN.scr` names differ from those of the same session without them, although the commands are documented as read-only and not logged. A saved session that names `eN` could break.
- m6: explain uses short thread names while diff's summary uses full names.
- m7: m14 (release fence on the writer) is explained with "(relaxed read, relaxed write)", which implies the write must change. It should mention the fence and say only the reader lacks acquire.
- m8: diff says "2 reads read from a different write" when one pair read the same label [3.3] with different values (m4, w1-2 vs w1-1).
- m9: m13 (a release sequence broken by a relaxed store) gets "never synchronized" and no reason. A sentence along the lines of "its acquire read [4.4] read t2's relaxed store, which is not in t1's release sequence" would be cheap to add.
- m10: m12b's assertion read of plain `data` after the sync is not reported by plain_flow (the plain read of the failing thread is missing).
- m11: The slice spends lines on "an earlier write of the writer's thread to a location the slice reads", e.g. `[2.49999] t#0: store relaxed x := 24999` in the 100k run. This is noise.
- m12 (pre-existing, not E1): c11session leaves `/tmp/c11session-*` directories (about 940 there now), and fails with "AF_UNIX path too long" when TMPDIR is long.

## Constraints

- **C1. conflicts-scene.cc depends on the compile directory, not on the suite order or E1.** suggest's `"pair"` lists the two sites by internal site id. Site ids are assigned in hash-table iteration order of the PC-keyed edge table (conflicts.cc, the `canon(e.k1)` loop and `swap = s1 > s2`), so the order follows the test binary's layout. I built the same test from three directories and linked each build to both libs:

  | compile cwd | E1 lib | c6166a4 lib |
  |---|---|---|
  | wt-e1 | `[":43",":77"]` (fails) | `[":43",":77"]` (fails) |
  | wt-next | `[":77",":43"]` | `[":77",":43"]` |
  | scratch | `[":77",":43"]` | `[":77",":43"]` |

  run.sh compiles from the caller's cwd. So the full suite run from wt-e1 always fails it, and run from wt-next it passes. This is why gate 26's 150 runs of one build never flipped. conflicts-reads.c has the same sensitivity: run.sh started from my scratch directory fails it 3 of 3 times on both libs.

  The goal and the commands are the same either way; only the pair's orientation flips. Fix: order a pair's sites canonically (file:line, or the goal's "run Y before X" order), or make the test's expect orientation-free. This is not E1's to fix.

- C2. Plain accesses are pseudo-events without values, as documented. explain therefore cannot say what a plain read saw.

## LLM usability of trace and explain

What is good:
- The one-line text format (`[T.k] thread: op mo loc -> value  site  <- writer  STALE: ...  sync(...)`) is dense, greppable and consistent with script labels.
- "threads:" headers keep it self-describing.
- The race, deadlock and message-passing summaries (m1, m6, m7, m8, msqueue) are what an agent needs: the two events, the missing edge, and which order to strengthen.

What needs work:
1. **Confidence.** The summary is written as fact even when a heuristic produced it (M2, M3). An LLM will act on "published the pointer before it was written". Heuristic sentences should be hedged, or should only be emitted when the evidence is direct.
2. **Length and ordering.**
   - The twophase summary is about 1,100 characters, and the closing sentence (t2's correct reads of t1's writes) is noise.
   - The full assertion message with the absolute /tmp path is repeated at the start of every summary. The site alone is enough.
   - Put the cause sentence first and the "main read X, last stored by" bookkeeping after it.
3. **The fix.** The agent still has to infer which access to change. A final "to forbid this: make [2.3] release (or [3.2] acquire)" line, or "needs seq_cst on both" for store buffering (m2), would close the loop. The information is already computed (the mo names of the non-synchronizing pair).
4. **Missing context.**
   - Frees (M4) and condvar notifies (M6c) are not shown.
   - Heap locations are raw addresses, with no allocation site.
   - For lost updates (M6a), the RMW split is invisible.
5. **Latency (M5).** An agent will call explain on long randomized runs of real programs. Minutes of blocking with no progress or budget will look like a hang.
6. `diff` is useful (first divergent step, then the reads paired), but it should use the same short names as explain.
