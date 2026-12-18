# Gate 65: codexfix (ee588e9..03c586d) + CDSPass (2e83767..ce78e0c)

**Verdict: NOT mergeable.** One major regression. It comes from #33 (the
volatile scheduling point) together with pass ce78e0c. The #37 data race
detector change (5b447dd) looks correct. I found no false reports and no
new missed races in it.

Baseline for comparisons: wt-gate64 (ee588e9) + wt-gate64-llvm (2e83767).
Under test: wt-codexfix (03c586d) + wt-g65-llvm/build/libCDSPass.so (ce78e0c).

Repros are in `status/review/gate65-repros/`:
- `build.sh` builds `X` against the branch and `build-base.sh` builds `X.base` against the baseline. Copy the repro dir to a scratch dir first, because outputs go next to the source.
- `run.sh prog 'opts'` runs a binary under `ulimit -v 8000000` and `timeout -s KILL 120`, then greps the summary lines.

## Major

### M1. Every native volatile access is now a recorded scheduling action. Ordinary programs get a false livelock bug, a too-long cutoff, or a -g event-bound cutoff.

`cds_volatile_point` creates a `THREAD_YIELD` ModelAction before every
volatile load and store. It does this even with a single thread, and even
when no other thread can run. There is no pass option to turn it off; it is
emitted even with `-cds-instrument-plain=false`. Three effects follow:

1. **False bug (randomized execution).** `note_progress` counts a yield as no progress.
   A loop that reads a volatile 65536 times with no plain store in between
   is reported as `[BUG] Livelock suspected`. This happens even in a
   single-threaded program.
   - `vloop.c`: a single thread runs `for (i = 0; i < n; i++) s += i` where `n` is a `volatile int`.
     - Branch, `-x3`: 3/3 executions buggy with `Livelock suspected: unresolved spin wait ... T1 main after vloop.c:6`.
     - Baseline: 3/3 bug-free, and the program prints `sum 4999950000`.
   - `vloop2.c`: the same loop in a worker thread while main waits in join. Branch 3/3 buggy, baseline 3/3 bug-free.
2. **-g cut off.** Each volatile access is an event, so the same programs
   exceed the 100000-event bound. The result becomes "0 complete, blocked
   1, INCOMPLETE (event bound reached)".
   - `vloop -g` and `vloop2 -g`: the branch is cut off. The baseline completes one execution.
3. **Time and memory.** These numbers come from `/usr/bin/time`.

   | Program (`-x`) | Branch | Baseline |
   |---|---|---|
   | `vperf.c` (2 threads, each increments its own volatile counter 1e6 times) | 2.57 s, 1.1 GB | 0.05 s, 8 MB |
   | `vperf10.c` (1e7 increments per thread, `-x1`) | 6.5 GB, "cut off as too long" | completes in 0.26 s, 8 MB |

   Slightly larger counts will exhaust an 8 GB limit.

Commands (in a scratch copy of the repros dir):
```
./build.sh vloop.c; ./build-base.sh vloop.c
./run.sh vloop '-x3'; ./run.sh vloop.base '-x3'
./run.sh vloop -g;   ./run.sh vloop.base -g
./build.sh vperf10.c; ./build-base.sh vperf10.c
ulimit -v 8000000; /usr/bin/time -f '%e s %M KB' env C11TESTER=-x1 ./vperf10      # (and ./vperf10.base)
```
The regression suite misses this because its volatile tests are tiny
(`volatile-spin.c` uses `-b 100`).

Suggested directions, any of which addresses the class:
- Skip the point, so no action is created, when `others_can_run(self)` is false. That fixes `vloop`/`vloop2`.
- Do not count volatile points toward the livelock window or the -g event bound unless the same thread keeps reading an unchanged volatile location.
- Do not keep a trace action per point.
- Have the pass skip volatile allocas that never escape.

Fixing it may take a policy decision for #33: what bounds a volatile-driven
spin when the points are not counted as actions.

## Checked and correct (no finding)

### #37 data race detector (5b447dd)
I read the code paths:
- `retainPlainWrite`, and `setAtomicStoreFlag` as used by `convertNonAtomicStore`
- `checkExpandedWrite<true>` (checks the plain epoch, keeps `plainClock` while `isAtomic`)
- the `atomraceCheckWrite` short path (checks the plain read; expands when the last write was plain)
- `atomfullRaceCheckRead` (uses `plainClock`)
- RMW and successful CAS now use `atomraceCheckWrite`; a failed CAS uses `atomraceCheckRead`

A stale `plainClock` is only consulted while `isAtomic`, and a later plain
write clears `isAtomic`. Thread-stack and heap shadows are still reset, by
threads.cc and by free.

| Probe | What it tests | Branch | Baseline |
|---|---|---|---|
| dr1 | plain constructor write, atomic store by the same thread, relaxed publication, atomic_ref load | race (random 138/300, -g) | missed |
| dr7 | plain init, then a synchronized atomic store by T2, then an unordered atomic load by T3 | race | missed |
| dr3 | unordered plain read, then atomic RMW | race | missed |
| dr5 | unordered plain write, then failed CAS | race | missed |
| dr8 | atomic store, plain read, unordered atomic store | race | missed |
| dr2 | release/acquire publication, then atomic_ref store/RMW/CAS chains across 3 threads | no race (random 300, -g 250 complete) | same |
| dr4 | plain reads released to an RMW thread, failed CAS after acquire | no race (random 300, -g 30 complete) | same |

All the new reports are real C++20 races: a conflicting pair, one access
plain, with no happens-before.

Shadow cost for mixed bytes (`drperf.cc`): about the same as the baseline
(5.0 s, 2.1 GB on both). Action storage dominates.

### Other areas
- **Volatile edge contexts** (`vedge.cc`: a static constructor, a thread_local destructor, an atexit handler, a global destructor): no crash or hang, same as the baseline.
- **Race reporting in model mode (1b09077):** the `finishRace` flag save/restore is sound.
- **#34 (`queue_predecessor`, `poll_writer`):** I read the code and found no crash paths. The inference only runs at the livelock limit, so it only changes the wording of a bug that is reported either way.

## Minor (2)

- **m1. (pre-existing, related to #37) An atomic load leaves no read epoch.**
  A plain store that runs after an unordered atomic load is therefore not
  reported. Under -g only one order is explored, so the race is missed
  outright.
  - `dr9.cc`: T1 does an `atomic_ref` load, T2 does `x = 5`.
  - `-g`: 1 complete execution, no race, on both the branch and the baseline.
  - Randomized execution finds it (300/300).
  - GenMC-style exhaustive mode should report it.
  - Fix: record atomic reads as reads for the plain-write check (a reader epoch with an atomic flag).

  Commands: `./build.sh dr9.cc; ./run.sh dr9 -g`.
- **m2. `merge_composite`: `learn = window == NULL`** disables persisting a
  learned merged block for the whole run whenever a window is configured,
  not only inside the window. Mixed-size accesses outside the window then
  get no composite history in later executions. Confirm this is intended,
  or restrict it to `window->open` / prefix replay.

## Not covered
I did not do deep probing of #36 window revisits or prefix width stability
beyond reading `scAddGraph`/`prune`. I relied on the caller's
regression, window-demo and persist runs for those.
