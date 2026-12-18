# Gate 41: hybrid step 14b (lazy prefix adoption; `-m` with windows and sessions)

Diff: `git diff 0006ced..scale-prefix` in `benchmarks/wt-prefix` (9f9055b lazy adoption, 5ff758c `-m` with windows/sessions,
406e6c1 scale test + `-m` fix, two merges of next). I ran wt-prefix's own `libmodel.so` (up to date: `make -n` is empty) against
lib-next (= 0006ced) with the lib-next plugin. To locate root causes I used a private, patched copy (since deleted) of
HEAD (only for diagnosis, never in the suite numbers). Logs, programs and reproducers are in
`benchmarks/logs/gate41/` (`$G` below); reproducers are in `$G/repro/`.

**Verdict: not ready.** I found four majors. Three are in lazy adoption (M1, M3, M4). One is a crash that `-m` with a window
reaches in both adoption modes (M2). There is also one scale constraint (C1) that the doc's table does not show.

## Suites

| Suite | Result |
|---|---|
| `test/regress/run.sh`, 3 shards, CDSPASS=lib-next | 445+523+465 = **1433 passed, 0 failed** |
| `fork-replay.sh` | **46/0** |
| `window-scripts.sh` | **9/0** |
| regress `session-*`, `window-*`, `explain-*` with `C11TESTER_ADOPT=eager` | **342/0** (eager and lazy meet the same expectations) |
| the same `session-*`/`window-*` with `REGRESS_EXTRA='-m 1 -f 1'` and `C11TESTER_MCHECK=1` | 295 passed, 31 failed, **0 MCHECK hits, no crash**. The failures: 27 are `-g` runs, which refuse `-m` (expected). The other 4 are window-collect's prefix-event count, session-sc's validator skipping (`-m`), and session-trace-msqueue (`-m` changes the randomized execution schedule, m4). |
| window-oracle `--fork-replay` on 4 random programs | fork vs replay: 30 windows, **308 window-execution scripts identical** |
| fixed-seed randomized execution with `-m` (20/10 and 1/1), lib-next vs scale-prefix, 9 test/hybrid programs + 14 random ones, output with code addresses filtered out | **46 runs, 0 differences**. The `--record` scripts are identical lib-next vs new, both with and without `-m` |
| GenMC corpus `-g -M genmc`, lib-next vs new, the author's 427-file list, 30 s | see "Corpus" at the end |
| Random hybrid programs (`$G/gen/gen2.py`: 2–3 prefix threads joined, then 2–3 window threads; plain stores to atomics, RMW/CAS, fences, a mutex). Five windows each (`--window-at` the window line ×2 seeds, `--window 12/25/40`), lazy vs eager, each with and without `-m 1 -f 1` (MCHECK). Run with the M1-patched private build so that M1 does not hide other bugs | see "Random programs" at the end |

## Majors

### M1 (lazy): a prefix plain store that a window access converts gets the wrong thread index and an empty view, so executions are lost and the window still says "exhaustive"

`TrustDriver::onNAWrite` is unchanged. It still finds the store's position by calling
`giOfAction(execActBySeq(storeclock))`. With lazy adoption, the prefix action at `storeclock` usually has no graph event yet:
- thread starts and other `TK_OTHER` events are never made;
- untouched groups are not made either.

So it falls back to `k = nextIdx[ctid] - 1`, the store thread's *current window* index. Eager adoption gives the prefix index;
`adoptNAWrite` has the right lazy branch (`seqEidx`), but `onNAWrite` was missed. The NA event then sits after the writer's
window events, and a reader's porf inherits them. With the k fixed there is a second half: `computePorf` of the NA event
calls `eventIndexFor(ctid, k)`, which returns -1 for an unmaterialized prefix event, so the view is empty.
`applyBackRev`/`porfContains` compare `view[ctid] >= idx` raw. A backward revisit therefore deletes the NA event, the kept
read still points at it, and the next execution is pruned with "recorded reads-from is not consistent".

Reproducer: `repro/m1-na-store-idx.c` (W: `data = 1; flag.store(rel); r1 = z.load(); x.store(1)`. R: acquire flag, then
atomic load of `data`, then `z.store(1)`).
```
C11TESTER_ADOPT=eager C11TESTER='--window 7 --seed 5' ./a.out   # complete 2 (= -g, = lib-next)
C11TESTER='--window 7 --seed 5' ./a.out                         # complete 1, "window: exhaustive"
```
- 27 of 48 windows (`--window 2..9`, seeds 1–6) differ.
- `test/trust/window-oracle.py` catches it: `na4.c: -g execution exec 3 cut 7/18: window (no cut) 1 complete vs 2 expected`.
- It also explains a lazy-only oracle failure on a random program (`gen/src/g104.c` cut 25/43: "3 complete vs 2 expected").

The author's suites miss it because their programs have no plain store that is first atomically accessed inside the window.

**Verified fix**, in the private build:
1. In `onNAWrite`, when `lazy && adopted && storeclock < seqBase`, take `k` from `seqEidx`, as `adoptNAWrite` does.
2. In `porfContains` and in `applyBackRev`'s NA `inview`, treat an NA event with `idx < prefixIdxOf(ctid)` as in every view.

With both, na4 has 0 differences over the 48 windows, the oracle passes on na4, and g104's cut-25 failure is gone.

### M2 (`-m` + window, eager and lazy): segfault in `onNAWrite` when collection freed the action that precedes a prefix plain store

The window converts a prefix plain store whose preceding action (`storeclock`) `-m` collected:
- `execActBySeq` returns NULL (the action is gone from the trace);
- `giOfAction(NULL)` dereferences it.

`C11TESTER_MCHECK=1` does not catch this; it crashes the same way.

Reproducer: `repro/m2-m-onNAWrite-crash.c` (p: two `fetch_add(y)`, then `*(int*)&x = 27`. main: 40 stores to y. The window
thread: `x.store(7)`).
```
C11TESTER='--window-at m3.c:21 -m 1 -f 1' ./a.out   # status 139: TrustDriver::giOfAction <- onNAWrite <- convertNonAtomicStore
C11TESTER='--window-at m3.c:21' ./a.out             # fine
```
- Same with `C11TESTER_ADOPT=eager`.
- A random program, `gen/src/g109.c` (`--window 25 --seed 2 -m 1 -f 1`), hit it too.

The M1 patch's lazy branch plus a NULL check fixes the reproducer.

### M3 (lazy + `-m`): colliding prefix-map keys for plain stores make every later window execution "not repeat", and the window says "exhaustive"

When the action at a plain store's `storeclock` was collected, `seqEidx[storeclock]` is -1, so `adoptNAWrite`'s lazy branch
gives `k = -(v+2) = -1`. All such stores of a thread at a location get the same `pmNAKey(ctid, -1, lc)`. The prefix map
keeps only the last `pmPut`. When the second window execution re-binds the group, a prefix read binds its rf to the wrong
NA event. Then either:
- "thread 2's read 3 reads another write than in the first window execution", or
- "event #15 of the prefix did not repeat".

Every later window execution is pruned as `WINDOW EXECUTIONS WHOSE PREFIX DID NOT REPEAT`. The summary line still says
`C11Tester: window: exhaustive` (m2). Eager adoption scans for the first unbound match, so it is unaffected.

Reproducer: `repro/m3-lazy-m-na-collide.c` (random program g114: p1 loops `fetch_add(x2)`; `*(int*)&x2 = 25`; `x2.store(2)`).
```
C11TESTER_ADOPT=eager C11TESTER='--window 40 --seed 3 -m 1 -f 1' ./a.out  # 4 window executions, complete 4
C11TESTER='--window 40 --seed 3 -m 1 -f 1' ./a.out                        # complete 1, pruned 2, "...DID NOT REPEAT: 2", "window: exhaustive"
```
- `gen/src/g149.c --window 25 --seed 2 -m 1 -f 1`: lazy 1 complete vs eager 27.
- MCHECK is silent.

Fix: index by `seqEidx` only when it is valid. Otherwise key on something unique: the store's own sequence number, or
`storeclock`.

### M4 (lazy): windows open on prefixes eager refuses; a window access to such a location then hits an internal error, prunes everything, and the window says "exhaustive"

Eager adoption checks every prefix read's rf at the opening and refuses the window on "thread T's read K reads from a write
that is not in the prefix". This happens when randomized execution forgot the location (`forget_location`: a TI-7 external write in an
uninstrumented library, or `convertExternalWrite`), leaving a `READY_FREE` write. lib-next refuses the same way.

Lazy adoption runs that check only when the group is made:
- If the window never touches the location, the window opens where eager refused. That is benign, but it is a claims
  difference: gen g111 and g164; m1.
- If the window does touch it, `touchLoc` prints `TruSt: internal error: a prefix location's events: ...` and prunes the
  execution. The window reports `complete 0, pruned 1` and **`window: exhaustive`**.

Reproducer: `repro/m4-lazy-forgotten-rf.c`. It is deterministic and race-free (built like `ext-write-same-thread.c`, with
SHLIB). p does `x.store(1); x.load(); native_store(&x, 2); x.load()`, and the window threads read and write x.
```
clang-21 -shared -fPIC -DSHLIB m4.c -o m4.so; build with -DSHLIB_PATH=\"$PWD/m4.so\" -ldl
C11TESTER_ADOPT=eager C11TESTER='--window 8 --seed 1' ./a.out  # refused 10 times ("...not in the prefix"), never opens (as lib-next)
C11TESTER='--window 8 --seed 1' ./a.out                        # "TruSt: internal error ...", 1 window execution (complete 0, pruned 1), "window: exhaustive"
```
`-g` explores 2 complete executions of this program.

Fix: have `prefixWalk` refuse on a read whose rf has no eager event (`READY_FREE`, or no `seqEidx`). That check costs one pass.
Also make a `touchLoc` failure mark the window incomplete rather than just pruning.

## Constraint (scale): a window that touches a location with a long prefix history is super-quadratic, and `-m` does not bound chains

The doc's table reproduces:

| N | Mode | Time | RSS |
|---|---|---|---|
| 10^5 | prefix only | 0.18 s | 102 MB |
| 10^5 | eager | 0.29 s | 135 MB |
| 10^5 | lazy | 0.28 s | 134 MB |
| 10^5 | lazy, no -m | 0.27 s | 135 MB |
| 10^5 | eager, no -m | 8.1 s | — |
| 10^6 | prefix only | 1.85 s | 137 MB |
| 10^6 | eager | 2.79 s | 400 MB |
| 10^6 | lazy | 2.77 s | 387 MB |
| 10^6 | lazy, no -m | 2.58 s | 1.05 GB |

But scale-prefix's window touches only `x` and `y`. Once the window touches the hot location, cost grows super-linearly in
both modes. The table's "lazy, no -m" column does not hold for such windows.

`$G/scale/sp2.c` is scale-prefix plus, in `ra`, `fetch_add(&counter)` and a load of `slot[1]`. Lazy, no -m:

| N | Time |
|---|---|
| 25k | 0.85 s |
| 50k | 3.35 s |
| 100k | 16.8 s |
| 200k | 79 s |
| 10^6 | out of model heap |

All of it is in the first window execution (`--window-budget 1` costs the same). Eager is no better (26 s at 10^5).
A relaxed load of `counter` alone (`sp3.c`) also grows super-linearly: 0.52 s → 1.85 s from 25k to 50k.

Mutexes: `-m` in hybrid mode keeps every chain action, so lock-heavy prefixes get no memory bound, and a window that takes the
lock is super-quadratic:
- `$G/fence/mx2.c`, `-m 1000 -f 10000`: 5k iterations 0.9 s, 10k 4.1 s, 20k 19.7 s. Lazy and eager are the same.
- `mx.c` (4×10^5 iterations, no window opens): `-m 1000` alone is 28 MB. With `--window-at nowhere.c:1` it is 596 MB,
  equal to no `-m` (594 MB).

So for RocksDB-like lock-heavy prefixes, `-m` plus a window gives neither the memory nor the time the doc suggests.
`-m 1000` does bound plain atomics: sp2 at 10^6 with `-m` is 2.6 s / 366 MB.

The 10^7 Recorder limit is as documented. At 3×10^6 with `-m 1000` and no `C11TESTER_HEAP_MB`, the run says "cut off as too
long ... the session's record" and then "window: never opened (its condition did not hold in any execution)" (m3).

## `-m` safety (point 2), apart from M2/M3

- I read the freeing rule against frozen, parked and sleeping threads, threads not yet created, and session randomized execution after a
  window. `computeMinimalCV` skips only completed threads, children inherit their creator's CV, and nothing is collected in
  trust mode. I found no hole.
- I tried to break coherence through a kept plain-contents write or kept RMW whose mo path to the shadowing write was freed
  (`$G/adv/m1.c`, `m2.c`, `m4.c`). No stale read appeared in randomized execution or in windows, with or without MCHECK.
- The release-sequence cache (`get_hb_from_write` before `rmw_conv`) covers relaxed, release and acq_rel heads. I found no
  case it misses.
- Condvar, semaphore and futex chains (`$G/adv/cv1.c`: waiters parked in the prefix, woken in the window) give identical
  lazy/eager and with/without `-m`, across 14 windows.
- SC fences kept in all modes have no measurable memory cost. `fm.c` with 2 threads × N SC fences, `-m 1000`: 20k fences
  is 67 MB on both libraries. Randomized execution SC fences is super-quadratic, but that predates this diff: 50k fences take 95 s on
  lib-next and 109 s here, and 20k without `-m` takes 8 s.

## Minors

- m1: Lazy adoption skips eager's per-read refusals for untouched groups (gen g111, g164: external writes in `pthread_once` /
  racy plain stores), so windows open where eager refused. The doc's "the window's claims ... are eager adoption's" is not
  exactly true. This is benign unless the window touches the location (M4).
- m2: `window: exhaustive` is printed even when `TruSt: WINDOW EXECUTIONS WHOSE PREFIX DID NOT REPEAT: n (... INCOMPLETE)` is
  printed: `cutSummary` ignores `numPrefixLost`. This predates the diff; M3 makes it reachable on deterministic programs.
- m3: An execution cut off by the Recorder's heap ("too long") ends with "window: never opened (its condition did not hold in
  any execution)", which misleads; it was cut, not unmet.
- m4: `-m` changes randomized execution schedules. This predates the diff: lib-next too, e.g. a `pthread_join` step moves (g140 `--record`
  diff). With and without `-m`, `--window N` therefore opens on different prefixes, and window sets differ legitimately (gen
  g140, g167, g123). The author's "0 differences with vs without -m" depends on schedules that happen to coincide. Scripts
  still replay across `-m`.
- m5: `ensureFullPrefix` materializes every group whenever the prefix has any SC fence. One cut-refused candidate in a window
  over a long prefix then costs a full eager adoption. Its `fullPrefix` flag is also not re-evaluated when a window SC fence
  appears after the first full check. That is harmless: untouched prefix events cannot close a psc cycle with window events.
- m6: `prefixActBySeq` prints an MCHECK line but does not stop the run, and its callers do not handle NULL (M2).
- m7: After `-m`, session-trace-msqueue's explain labels differ (`[3.7]` vs `[3.8]`) because a different execution is buggy
  (m4). Expectations written without `-m` do not carry over.

## Checked, no finding

- Mixed sizes: windows refuse them as before, the same in both modes (`$G/adv/mw.c`).
- Frees: freed and re-malloced memory, lazy vs eager (`$G/adv/fr2.c`); eager refuses where lazy opens (m1).
- finish=run with frozen threads touching late locations: 12 random programs × 3 windows, `--window-finish`, lazy = eager.
- SC: prefix SC events at untouched locations cannot be in a psc cycle with window events (a window event needs an
  eco/hb edge into them), so dropping them under the cut and in the no-cut check is sound.
- `pfxOrder`, `scfast` rebuild, stamps and `cutTo` versus group materialization: a group's stamps are contiguous and below
  every window event at its location, so cuts and revisits keep or drop whole groups.
- Session images, the nest token, kept states: covered by fork-replay (46/0) and the eager-mode regress run.

## Random programs
300 programs, 5 windows each, run with the M1-patched private build (`$G/gen/res2.txt`). LE = lazy vs eager differ; MLE = the same with `-m 1 -f 1`; M = with vs without `-m` (lazy).
- LE (12): g111 g123 g164 g172 g184 g21 g227 g27 g285 g34 g53 g70. In every one, lazy opens a window that eager refuses ("reads from a write that is not in the prefix"), so this is M4/m1. g21, g184 and g285 also hit M4's `TruSt: internal error` with everything pruned.
- MLE (10): g114 g149 g170 g176 g184 g196 g21 g219 g269 g83. Lazy finds fewer completions or more prunes ("prefix did not repeat"); this is M3, plus M4 in g21 and g184.
- M (19): schedules differ with `-m` (m4), so different prefixes open. Not a finding by itself.
- No crashes and no MCHECK hits with the patched build. With the original library, a partial run also showed M1 (g104, g119, g130, g132) and the M2 crash (g109).

## Corpus
`$G/corpus/out.0{0,1}`: 320 same, 54 do not build, 52 hit the 30 s cap on lib-next. One DIFF (IRIW-iter0) was a load-induced timeout on one side; rerun alone, both give 1 complete (7224 blocked) in 8.8 s. So `-g` counts are unchanged.
