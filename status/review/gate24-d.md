# Gate 24: step D (the conflict map), review

Diff: `wt-d`, `git diff de7ff0f..agent-d` (a808da2 bed0320 05a57f9 84ebacf 419569a 9035736).
Runtime: wt-d/libmodel.so (built from agent-d HEAD). Baseline: lib-next (de7ff0f). Pass: lib-next/libCDSPass.so.
Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate24/` (called `$G` below).

## Verdict

**Not ready.** With `--conflicts` off, it is clean: schedules are identical, speed is within 3%, regress passes 942/942, fork-replay passes 19/19, and no bug or race count changes.
With `--conflicts` on, I found five majors:
- two hash and complexity problems that make collection hang on ordinary programs (100x slower or worse);
- an out-of-memory exit on the largest corpus binary;
- a lossy read shadow that reports "one-order" falsely;
- a trace-hash change that makes scripts recorded with `--conflicts` fail to replay without it.

The 16th lock is also counted as "unprotected". The doc says such locks are folded into `lock#other`.

## Majors

### M1. The shadow's address hash clusters byte and array accesses, making collection quadratic (hang)
`addr_hash` is `(a >> 2) ^ (a >> 21) * 0x9e37` with linear probing. Consecutive bytes share a hash, and consecutive words take consecutive slots. A buffer or array filled in a loop therefore becomes one long probe cluster, and each insert walks it. This is the same bug that `test/regress/perf-sc-store-array.c` was written to catch in obj_last_sc_map; the conflict shadow brings it back.
- `perf-sc-store-array.c` (regress, 400k atomic stores to two arrays): **1.03 s off → 85.6 s per execution on**. In my schedule run it timed out at 40 s after one execution.
- `$G/st/bytes.c` (one thread fills a 128 KB `char` buffer with plain stores): **0.01 s → 11.6 s**.
- RocksDB `db_write_test` ConcurrentlyDisabledWAL/0, `-x5`: **13.5 s off → 32.0 s on (+136%)**. The author reports +8–15%.
- Confirmed with a scratch build (`$G/wtc2`) whose only change is `addr_hash = mix64(a)`: perf-sc goes to 1.13 s, bytes to 0.06 s, and RocksDB to 14.06 s (+4%).

Reproducer:
```
LD_LIBRARY_PATH=wt-d C11TESTER='-x1 --conflicts' $G/sched/bin/perf-sc-store-array.c.exe
```
Fix: use a real mixer (mix64) for the address hash. Also add perf-sc-store-array and a byte-buffer test to regress with `--conflicts`.

### M2. `conflicts_choices` is O(|may-read-from|²) per read, with `happens_before` in the inner loop (hang)
It is called on every atomic read when on. A location with many stores and a relaxed reader gives large rf sets, so collection becomes cubic in the program's length.
- `$G/st/quad.c` (two writers store N times to one atomic, one reader loads N times):

  | N | off (one execution) | on (one execution) |
  |---|---|---|
  | 250 | 0.01 s | 0.10 s |
  | 500 | 0.02 s | 0.60 s |
  | 1000 | 0.05 s | 5.05 s |
  | 2000, `-x5` | 0.85 s | 203 s |

- Removing the call (scratch build `$G/wtc3`) restores 0.07 s.
- Real programs hit this with stats counters, progress flags and spin-polled words.

Fix: bound it. For example, count candidates only when |set| is at most K, else report "many". Or compute "hidden" with one pass over the mo-sorted candidates.

### M3. `--conflicts` exits with out-of-memory on the largest corpus binary (default settings)
`load_lines` copies the whole `.debug_line`, **and `.debug_str`**, into the model heap. `.debug_str` is read for every binary but is needed only for the v5 `DW_FORM_strp`. The row vector is also in the model heap. In plain randomized execution the model heap is 200 MB: `options_want_big_heap` does not know about `--conflicts`.
- ClickHouse `c11_unit_tests_dbms` (`.debug_str` 396 MB, `.debug_line` 196 MB):
  ```
  cd src/clickhouse/build-c11/src; LD_LIBRARY_PATH=wt-d C11TESTER='-x2 --conflicts=m.json' ./c11_unit_tests_dbms --gtest_filter='MemoryTracker.*'
  ```
  This prints `out of memory for the model's non-snapshotted heap (205752297 more bytes)` and exits; the run is lost.
- With `C11TESTER_HEAP_MB=3000` it works, but it takes 18.4 s instead of 0.9 s (about 17 s of DWARF loading, sorting and scanning) and 2.1 GB RSS.

Fix:
- mmap the sections read-only instead of copying them;
- do not load `.debug_str` unless a unit needs it;
- keep rows compact, or load them lazily per CU;
- make `--conflicts` pick the big heap.

### M4. The read shadow keeps one read per thread, so earlier reads by the same thread are lost and one-order is reported falsely
In `access()`, a thread's second read of a location (at another site) overwrites that thread's read slot. If the other thread's write comes later, the edge from the first read to the write is never recorded. Check-then-use code (`if (p->x) … p->x`) is the common case, and the check is usually the interesting site.
- `$G/c/twice4.c`:
  - the reader loads x at line 7 (A), then at line 8 (B), then sets f;
  - the writer stores x (line 5) once early and once after seeing f;
  - in all 100 recorded executions the order is `5;7;8;5`, so A ran before the second W every time.
- The map says `twice4.c:5 twice4.c:7 W/R ab 100 ba 0 one-order`.
- `suggest` would tell the agent "run twice4.c:7 before twice4.c:5: seen only the other way", which every execution already did.
- `$G/c/twice3.c` (only the late write): the pair (7, 5) is missing from the map entirely.

Reproducer:
```
LD_LIBRARY_PATH=wt-d C11TESTER='-x100 --seed 2 --conflicts=t.json' $G/c/twice4
```
Fix: keep one read slot per (thread, site) for a few sites. Or record the read→write edge for every distinct read site since the last write.

A related loss: only two reader threads are kept, and the older one is evicted. Many-reader locations can lose read-before-write edges in the same way.

### M5. `--conflicts` moves mmap'd addresses, so scripts recorded with it fail to replay without it
The ~200 MB of tables reserved at init shift later mmaps (thread stacks, mmap'd heap). Schedules are unchanged: the step lines of all 313 regress programs are identical, ignoring comments. But `expect-hash` differs on 13 programs (collect-join, cxa-guard, free-collect, free-plain-last, pass-memcpy-inline, qt-ref-reuse, rwlock-canonical-slot, session-names*, stack-reuse, timeout-plain-effect-stack, trust-ctid-reuse, trust-na-write-moves).

```
X=$G/sched/bin/collect-join.c.exe
C11TESTER='-x 30 --seed 3 --record=rec/e%d.scr --conflicts' $X
C11TESTER='--replay=rec/e10.scr'               $X   -> "trace hash differs ... script failed"
C11TESTER='--replay=rec/e10.scr --conflicts'   $X   -> "trace hash matches"
```

This is the agent's main path: randomized execution with the map, find a bug, then replay or open a session without `--conflicts`. Programs whose control flow depends on addresses would also behave differently with the option on.
Fix: reserve at a fixed far address (MAP_FIXED_NOREPLACE hint), or reserve the same region whether or not the option is on.

### M6 (counts). Locks past the 15th are reported unprotected; the doc says they are folded
`LK_OTHER` (bit 15) is masked out of `l1 & l2 & LK_MASK`, so two accesses under the same 16th-or-later lock count as **unprotected**. The doc (session.md hints) says such locks are folded into `lock#other`; no name is ever made for bit 15.
- `$G/c/many.c`: main locks 15 other mutexes first; then two threads do `counter++` under `ms[15]`. The map reports `unprotected: 200, why: unprotected,plain,ordered` and no locks.
- Fine-grained locking (per-bucket, per-node) passes 15 locks quickly.

Fix:
- assign bits per lock address with a small hash and accept rare aliasing;
- or treat bit 15 on both sides as "unknown": neither protected nor unprotected.

Make the doc match whichever is chosen.

## Minors (one line each)

- m1. An RF-only pair (the read never met that write in the shadow, e.g. a stale read) gets neither `unprotected` nor `protected`. The stale-read pairs lose +8 and look lock-protected by omission (`$G/c/stale.c` rank 3: `unprotected: 0`, no locks).
- m2. When the shadow fills (512k locations per execution, `dropped.locations`), every later new location is ignored, including the shared ones touched after setup. Surviving atomic pairs then show `unprotected: 0` (`$G/st/churn.c`). Consider evicting, or at least say so per pair.
- m3. A DWARF 2–4 module whose rows exist but whose file table is empty crashes (SIGSEGV). `files.push_back(0)` points at `lfiles[0]` while `lfiles` is empty (`$G/dw/locks-nofiles.x`). A file index out of range silently maps to the module's first file.
- m4. Compressed debug sections (`-gz`, `-gz=zstd`) give no lines. Sites are `FUNC+0xOFF`, gracefully, but undocumented.
- m5. 53 of 2483 RocksDB sites and about half of the MTGS atomic sites have `func: ""` (`sym_line_find` plus `sym_at` misses inlined or header lines).
- m6. Atomic sites inside a non-inlined wrapper all collapse to one line (RocksDB `util/atomic.h:61`, rank 5, `func ""`). Pairs from unrelated objects merge (see constraint c2).
- m7. Plain reads never get `rf` or `read_from` rows (`note_edge` extra=0). session.md says plain reads record "the last writer".
- m8. session.md says `conflicts` defaults to `top` 20; the code uses 10.
- m9. `"more":{"top":N}` cannot page: asking for top=N returns the first rows again. Add `skip=`/`offset=`.
- m10. The doc says threads with an id over 256 are "folded"; the code drops them, and they are not counted in `dropped`.
- m11. The agent guide cites `test/hybrid/hashtable.cc`, which is not on this branch (it is A2's).
- m12. `sites_json` is O(sites × rfs) at the end of the run (up to 16k × 64k).
- m13. Python `run_random()`: on `timeout=` it raises `TimeoutExpired` and the map is lost; there is no partial file and no periodic flush. No orphan processes were left (checked).
- m14. Python `run_random()` does not report the seed used when `seed=None`, and returns no bug scripts.
- m15. `HELD_MAX` 8: a ninth held lock sets a mask bit that the next unlock clears.
- m16. Address-keyed shadow: heap reuse can make pairs between unrelated objects (no case reproduced; c11tester's malloc did not reuse in `$G/c/reuse.c`).
- m17. Off: ms-queue is +2.1%, inside the budget but near it (see Throughput).

## Constraints

- c1. Locks built from user atomics (linuxrwlocks, user spinlocks, futex locks) are never seen as locks. Every pair under them is "unprotected".
- c2. Sites are lines without a call context. Helpers and wrappers (inlined plain helpers, out-of-line atomic wrappers) merge all their callers' pairs. A1's function-event shadow stack could supply the caller.
- c3. The random tester itself rarely interleaves the two threads' early accesses: `both.c` saw t2's store first in 0 of 200 base runs. "one-order" then often reflects the scheduler's bias, not the program. That is arguably the point, but `suggest` does not distinguish it from program-forced order (conflicts-basic's x pair is forced by the f spin).

## What was run

**Regress and oracles**
- `test/regress/run.sh`, CDSPASS=lib-next: **942 passed, 0 failed**.
- `test/hybrid/fork-replay.sh`: **19 passed, 0 failed**.

**1. Schedules**
- Setup: every regress program (313 built), `-x 30 --seed 3 --epoch=<fixed> --record=rec/e%d.scr`, run under base (lib-next), base again, wt-d off, wt-d on, and wt-d on again.
- Step lines (comments and `expect-hash` stripped) are identical base = off = on for every program, except:
  - six programs that differ base against base (aslr-reexec, fd-pipe-full-fork, sc-giveup-replay, script-checks, script-replay, seed-determinism);
  - sleep-poll-forever (1 execution, timeout);
  - perf-sc-store-array (on timed out: M1).
- Base against off differs only in comments and `expect-hash` (libmodel offsets of runtime words in the fd tests: the library grew). Off against on: `expect-hash` on 13 programs (M5).
- The JSON map is byte-identical across two on runs for every program (deterministic). Bug and race counts off = on for every program except perf-sc (timeout).

**2. Stress**
- 64 threads (`t64.c`): fine, +12%.
- Heap churn, 1M malloc/free (`churn2.c`): same time and RSS off and on.
- Shadow overflow (`churn.c`, 1M-int array): drops reported, no crash.
- Big C++:
  - RocksDB `db_write_test`: M1;
  - ClickHouse dbms: M3;
  - pcsx2 MTGS harness: +7%. Its known F1 pair (WorkSema::Reset `Semaphore.cpp:137` against the NotifyOfWork fetch_add `Threading.h:199`) is **rank 3**, `one-order,unprotected`.
- Binaries with no debug info, `-gsplit-dwarf`, `-gz` and `-gz=zstd`, DWARF 2, 3 and 4, `-gline-tables-only`, and corrupted `.debug_line` (random bytes, huge unit length, bad v5 header, bad file index): all ran and degraded gracefully, except m3.
- 10-minute randomized execution: ms-queue `-x 450000 --conflicts`. It ran 557 s (808 executions/s, the same as `-x3000`'s 800/s), RSS stayed at 45 MB, and the map was written (26 pairs). The store is fixed-size, so it does not grow. One unexplained observation: an earlier run with `-x 100000000` under `timeout -s INT 600` did not exit on SIGINT. Its RSS was flat; I killed it after 14 minutes. A 5-second SIGINT test exits cleanly on both base and wt-d. Not investigated further.

**3. Flags, against hand-worked truth**

| program | truth | map |
|---|---|---|
| `locks.c`, same mutex | protected | `protected,ordered`, locks `[m]` ✓ |
| `locks.c`, m1 against m2 | unprotected | `unprotected`, race also reported ✓ |
| `hb.c`, data handed off through a release/acquire flag | ordered | `concurrent 0` ✓ |
| `hb.c`, relaxed flag | concurrent | concurrent, race ✓ |
| `stale.c` | reads that can read stale | stale counted; the post-join read has choice 0, so it is not never-stale ✓ |
| `conflicts-stale.c` | never-stale | ✓ |
| `nest.c`, 9 nested locks | protected | ✓ |
| `many.c` | protected | unprotected ✗ (M6) |
| `twice3.c`, `twice4.c` | see M4 | ✗ |

**4. LLM usability** (below).

**5. Throughput.** Median of 7 alternating runs, `--seed 1`, rebuilt with the lib-next pass:

| program | base | off | on | on, sample:4 |
|---|---|---|---|---|
| bm-atomic `-x4` | 4.658 s | -0.2% | +5.7% | +0.6% |
| ms-queue `-x3000` | 3.376 s | +2.1% | +11.2% | +5.3% |
| linuxrwlocks `-x3000` | 2.968 s | +0.9% | +6.7% | +2.8% |

Off is within 3%, which matches the author. On matches on these three, but not on real programs: RocksDB +136% (M1), quad (M2).

## LLM-usability critique

- **Reply size and clarity are good.** `conflicts` (top 10) on a small program is about 1.2 KB. Each row says what, where, how often and why in about 400 bytes, and `why` reads well. `threads` gives A1 names that can be pasted.
- **Missing per-row honesty.** Nothing marks a row as affected by `dropped`. "one-order" does not say whether the order is forced by the program or is only what the scheduler happened to do. "unprotected" does not say "no pthread lock seen" (c1). Add `"locks_seen":false`, or name the evidence in the row.
- **`suggest` emits commands that do not run today.** All three were rejected in a live session:
  - `hold …` → unknown command;
  - `run_until /main/t2…: at=…` → bad argument;
  - `window threads=…` → bad stop.

  The reply does not say this. Only session.md and the agent guide say "until they are merged, use the parts". The fallback (`run_until at=A thread=T` then `run_until at=B thread=T2`) does not hold T, so the scene is not built.

  Until A2 and B merge, the reply should carry a `"needs":["A2 hold","B window threads="]` field and a `"now"` list of runnable commands, or say plainly that no runnable scene exists yet.
- **`suggest` on a program-forced order** (conflicts-basic rank 1: t2 spins on f, which t1 sets after x) proposes a scene that can never be reached. A2's stall report would catch it, but `suggest` could flag "B's thread waited on a read of A's thread before B" cheaply.
- **Paging** (m9), and `run_random()` losing everything on timeout (m13), will cost agents round trips.
