# Gate 59: pilot-b (interactive pilot, Batch B)

Diff: `git diff next..pilot-b` at c07001d (694 lines). The worktree build was already current, so `make` did nothing.

## Verdict: PASS, no majors

Tests:
- `test/regress/run.sh` (full, lib-next CDSPass): 1869 passed, 0 failed.
- `test/hybrid/fork-replay.sh`: 58 passed, 0 failed.
- `test/hybrid/persist.py` (TMPDIR=/tmp/claude-1000/g59): all passed, including test_pilot_b.

Probes (in the gate59 scratch directory):
- **The old saved suggestion form still replays.** The pre-change commands (`hold R at=hashtable.cc:43; run_until W: at=hashtable.cc:77; window threads=R,W; explore`) run unchanged on the new library. The result is exhaustive=true with the Abort bug. `hold` is still a command.
- **The bounded_window syntax works.** It was tested with full thread names that contain `:` (`end=/main/reader@hashtable.cc:116#0:return=ht::Map::get,...`). The explore was exhaustive, and the claim lists the return end points.

What was checked for majors:
- **Memory: addf.** When the text is over 512 bytes, `TextBuf::addf` grows its `PVec<char>` with `model_realloc`. That is the model heap, which the program cannot see, and growth is bounded by the formatted length. `va_copy` and `va_end` are paired correctly.
- **Memory: SITE_W=160 buffers.** These are in the trace arena (`ar_alloc`, a private mmap) or are small stack arrays: `sites[2][160]` and `Extra ex[24]` inside an arena-allocated `Explain`.
- **Allocation rule.** No new allocation becomes an action's location or value.
- **Hidden cost: TI-55.** The new path runs only when `conflicts_enabled()` is true and stacks are off. Its cost is per thread creation; it adds no per-step cost.
- **Hidden cost: in:FUNC.** It is reached only through `in:` queries, and the per-step recheck is bounded by watches × threads × stack depth.
- **Hidden cost: loc_frame.** It is computed only while building replies.
- **Determinism.** No script-format or trace-hash change. The thread names in one-shot `--conflicts` maps change, as intended. The conflict map does not key on thread names (`p.ta` and `p.tb` are example names only), so older maps on disk stay compatible.

## Minors (batch for the final review)

1. **bounded_window is missing for the flagship hashtable pair.** The conflict map gives site hashtable.cc:43 `func:""` (from `conflicts top=1`), so `suggest 1` emits no `bounded_window`, even with `-cds-func-events=user`. A user who passes `bounded=True` silently gets the unbounded window.
2. **in:FUNC demangles on every step.** `on_stack` → `sym_name_matches` → `name_match` with `dem==NULL` runs `model_demangle` for each frame, each thread and each watch, on every step and in `sched_hook`'s `wants()`. Caching the match per `cds_func_desc` would remove it (perf, deferred).
3. **Long bounded_window text is cut silently.** `suggest_json`'s `ends[1300]` takes `c2` (up to 1300 bytes) plus two function names, and `snprintf_` truncates long queries or templated names without warning.
4. **Commas in function names break the end= list.** The `end=` list is split on `,`, so a FUNC whose demangled name has template arguments containing commas (`f<int, int>`) would break `bounded_window`.
5. **thread= and not-thread= see one example name per side.** They test only the pair's first-seen names (`p.ta`, `p.tb`), so a pair also reached by other threads can be filtered wrongly. The docs should say this.
6. **`init_func` has edge cases.** It misses destructors, which is arguably intended. It also treats a function that shares its namespace's name (`ns::ns`) as a constructor.
7. **`func_stack_owner` can mislabel locals.** An address below the innermost instrumented frame is credited to that frame, which may be a non-instrumented callee or a dead frame. The result is only a reply label.
8. **The new claim wording repeats "exhaustive".** The claim reads "exhaustive relative to the prefix: ... (exhaustive modulo prefix-first order (N candidates ...))".
9. **suggest still says "held side".** Its `needs` and comments use "the held side" and "the other side" (holdA), but both sides are now held.
