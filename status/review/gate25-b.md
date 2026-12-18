# Gate 25: agent API step B — window threads, end points and stalls (agent-b)

Reviewed: `git diff e3c1610..agent-b` in /home/bdemsky/mc/benchmarks/wt-b (commits 63cd5ee, 66dc74e,
908738e, 7bf95e7). Build: the worktree's libmodel.so (up to date; `make` had nothing to do) with
lib-next/libCDSPass.so. Baseline: lib-next/libmodel.so (e3c1610).
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate25/

## Verdict

**Two majors.** Both make a window report "exhaustive, buggy 0" while hiding a deadlock:

- **M1:** `--window-threads` keeps its resolution from a refused attempt, so the window can later open
  with no window thread at all.
- **M2:** a definite mutex deadlock among window threads is reported as "stalled" whenever any other
  window thread is stalled.

Otherwise the core claim held up. Window threads, frozen threads, stale reads of frozen threads'
prefix writes, frozen threads holding a mutex or spinning, and end points (`at=`, `read()==V`) all
matched an independent -g projection, including the stalled executions. That check used my own
extension of the oracle.

The prim default change leaves every existing regress session's behaviour unchanged. Speed is
unchanged.

## Test results (all runs finished; no processes left)

**Author's suites:**

- **regress** (`CDSPASS=lib-next`): 953 passed, 0 failed.
- **window-oracle `--fork-replay`:**

  | mode | windows | failed | other |
  |---|---|---|---|
  | default | 204 | 0 | |
  | `--park` | 331 | 0 | 475 fork-vs-replay comparisons identical |
  | `--fd` | 90 | 0 | |
  | `--threads` | 301 | 0 | 21 with an S-cut loss; 863 scripts identical |

- **test/hybrid/fork-replay.sh:** 27 passed, 1 failed, not "23/23". The failing test is
  session-scene-ht.cc: `expect via=kept` fails under `--window-replay`. It fails on the baseline lib
  too, so it predates B. 7bf95e7 exposed it by adding the `.cc` sessions to fork-replay.sh (minor
  m7).

**Additional oracle runs** (`--threads --fork-replay`, my programs in `scratch/or/`), all 0 failed:

| program | windows | what it covers |
|---|---|---|
| stale.c | 178 | a frozen thread's prefix writes `x=1`, `x=2`, then `fl`/`y`; window threads read `x` stale, read through `fl`, RMW `y` |
| rmw.c | 202 | RMW chains through a frozen thread's RMW |
| awaitf.c (`--prim=event`) | 114 | frozen thread holding a mutex; frozen thread parked mid-spin on a flag a window thread sets |

An RMW cannot be split by a cut: `chosen_forced`/`action_select_next_thread` never split RMWR/RMW,
and a script step is a whole RMW. So "frozen mid-RMW" cannot happen.

**Stalled executions, independently checked.** The `--threads` oracle compares only *complete*
window executions. When main is a window thread and any live thread is frozen, every window
execution stalls at main's join. Those comparisons are therefore vacuous (expected = got = {}).

I patched a copy of the oracle (`scratch/or2/ora2.py`) to check them:

- main stops at its first join of a frozen unfinished thread;
- blocked (= stalled) window executions are compared too.

All runs without an end point matched -g, with no missing or extra executions:

- stale.c, rmw.c;
- sb-three.c and mp-two-writers.c, under the S-cut rules.

The only mismatches were variants where main joins a thread stopped at its end point. My patch
does not project that case.

**More end-point grammar** (`scratch/or2/ora3.py`, `ora4.py`; loopr.c has a loop of reads):

- `read(FILE:LINE)==V` and `read(...)==V#K`: all windows matched -g.
- `at=FILE:LINE#K`: matched only once I stopped counting the thread's pending action at the opening.
  With that change, all 546 windows passed. See minor m1.

**Prim default.** I compared all 28 regress session tests (`session-*.c/.cc`, built with their
CFLAGS) under three settings: the new default, explicit `--prim=word`, and the baseline lib. I
normalised the transcripts first: libmodel offsets removed, and the new
`scope/claim/exhaustive/stalled/warning` fields dropped.

- **Identical** except for:
  - state-script line numbers in "diverged at line N" (+1, because scripts now carry
    `options --prim=event`);
  - the trace `hash` in `state` replies (word vs event, and libmodel addresses).
- **Random/explore counts:** the same everywhere.
- **Baseline-saved session:** a session file saved by the baseline (word mode implied) for a program
  with mutexes in the window replays on B with every expect passing. -g counts under word and event
  are identical on mutex-three.c, a mutex counter and a condvar+trylock program. Only windows that
  word mode refused now open (minor m9).
- **State scripts** now carry `options --prim=event`, so `--replay` outside a session repeats
  cleanly.
- **There is no other saved-session corpus.** The only session files in the tree are those in
  test/regress.

**Fork vs replay, and script replay:**

- **Fork vs replay:** the `--threads` oracle's comparisons above, plus session-window-ht.cc under
  fork-replay.sh, were all identical.
- **Script replay:** all 42 `w*.scr` from a window with `window-threads 2,3` and
  `window-end 2:read(loopr.c:7)==1` replay with `--replay`, with no divergence.
- **-g:** `-g --replay w.scr` refuses with a clear message.
- **Session continue:** `continue 1` → `release all` → `random 5` / `run_until end` works from a
  threads-window execution, both forked and with `--window-replay`. Frozen threads run again, and a
  new plain window from there has no stale threads.

**Python:**

- **Demo:** `test/hybrid/window-demo.py ./ht` (hashtable.cc, `-cds-func-events=user`) works:
  `exhaustive=True`, 3 executions, 1 buggy, regression saved.
- **Error replies:** probed for bad `threads=`/`end=` (see the LLM section).

**Speed** (same binaries, alternating libs, idle machine):

- Randomized execution hashtable `-x 3000`: median 3.49 s (base) vs 3.51 s (B), +0.6%.
- `-g` stale.c, 8 runs: median 1.220 s vs 1.222 s.
- Hot path: outside a window, `window == NULL` short-circuits every new check
  (`window_has_stops`, `window_end_kind`, `window_thread_frozen`).
- Within the 3% budget.

## Majors

### M1. `--window-threads` keeps a refused attempt's resolution: the window opens with no window thread and says "exhaustive"

`open_window2` resolves `threads=`/`end=` only while `!window->resolved`. `window_resolve_threads`
sets `resolved = true` and the frozen mask as soon as the names resolve. If that attempt is then
refused for another reason, the flag and mask stay in the WindowSession, which outlives the
execution. Typical causes are `prim_refuses` (the default `--prim=word` with a mutex in the prefix)
or `window_validate`.

A later attempt, in another execution or at an earlier step, reuses the mask at a different state.
The threads that existed at resolution are frozen. If the listed threads do not exist yet, nothing
can run: the execution "completes" at once, the script line is `window-threads ` (empty), and the
summary says exhaustive.

Reproducer (`scratch/dl/abba.c`; built as in run.sh; CLI default `--prim=word`):

```c
pthread_mutex_t A = PTHREAD_MUTEX_INITIALIZER, B = PTHREAD_MUTEX_INITIALIZER;
atomic_int x;
void *t1(void *a) { pthread_mutex_lock(&A); pthread_mutex_lock(&B); pthread_mutex_unlock(&B); pthread_mutex_unlock(&A); return 0; }
void *t2(void *a) { pthread_mutex_lock(&B); pthread_mutex_lock(&A); pthread_mutex_unlock(&A); pthread_mutex_unlock(&B); return 0; }
void *f(void *a) { atomic_store_explicit(&x, 1, memory_order_relaxed); atomic_store_explicit(&x, 2, memory_order_relaxed); return 0; }  /* line 7 */
int main() { pthread_t a, b, c; pthread_create(&c, 0, f, 0); pthread_create(&a, 0, t1, 0); pthread_create(&b, 0, t2, 0);
             pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0); return 0; }
```

    C11TESTER='-v --seed=1 --window-at=abba.c:7 --window-threads=3,4' ./abba.exe
    ... window refused in execution 1: no thread matches '3' here ...
    ... window refused in execution 1: the prefix used a mutex, whose state the window cannot take over
    C11Tester: window opens in execution 2 after step 3 (3 prefix events, 2 threads)
    C11Tester: window: ... 1 window execution (complete 1, blocked 0, pruned 0, buggy 0, stalled 0)
    C11Tester: window: window-threads
    C11Tester: window: exhaustive

`-g` on the same program reports the deadlock. The doc's own CLI example is
`--window-at ht.cc:43 --window-threads=writer#0,reader` (doc/windows.md), which is exactly this
path. Sessions are not affected, because `cmd_window` makes a fresh WindowSession each time.

**Fix:**

- Re-resolve on every first-open attempt: clear `resolved` and the masks when an attempt is refused,
  or resolve unconditionally when `first`.
- Refuse a window in which no listed thread exists and is unfinished.

### M2. A definite mutex deadlock among window threads is reported as "stalled" when any other window thread stalls

`window_end_kind` returns `WEND_STALLED` as soon as any waiting window thread "needs" an idle thread.
It returns `WEND_DEADLOCK` only if *every* waiting thread is a mutex/join waiter whose holder is not
idle. A mutex cycle among window threads is a deadlock whatever the frozen threads do, since they
cannot release mutexes held by window threads. But if a third window thread is spinning on a flag
that only a frozen thread sets, the whole execution is classified stalled ("not a bug") and the
stall reason names only the spinner.

Reproducer (`scratch/dl/abba3.c`):

```c
pthread_mutex_t A = PTHREAD_MUTEX_INITIALIZER, B = PTHREAD_MUTEX_INITIALIZER;
atomic_int fl;
void *t1(void *a) { pthread_mutex_lock(&A); pthread_mutex_lock(&B); pthread_mutex_unlock(&B); pthread_mutex_unlock(&A); return 0; }
void *t2(void *a) { pthread_mutex_lock(&B); pthread_mutex_lock(&A); pthread_mutex_unlock(&A); pthread_mutex_unlock(&B); return 0; }
void *t3(void *a) { while (!atomic_load_explicit(&fl, memory_order_acquire)) ; return 0; }
void *f(void *a) { atomic_store_explicit(&fl, 1, memory_order_release); return 0; }   /* line 8 */
int main() { pthread_t a, b, c, d; pthread_create(&a, 0, t1, 0); pthread_create(&b, 0, t2, 0);
             pthread_create(&c, 0, t3, 0); pthread_create(&d, 0, f, 0);
             pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0); pthread_join(d, 0); return 0; }
```

    C11TESTER='--prim=event --seed=1 --window-at=abba3.c:8 --window-threads=2,3,4' ./abba3.exe
    C11Tester: window: ... 9 window executions (complete 0, blocked 0, pruned 2, buggy 0, stalled 7)
    C11Tester: window: stalled (...); the first: main/t3@abba3.c:13#0 spins on fl; only a thread that
               does not run in the window can write what it waits for; it needs thread 1 5
    C11Tester: window: exhaustive

Without t3 in the window, the same AB-BA cycle is correctly a bug ("Deadlock detected (the window's
threads wait for each other ...)"; abba.c with `--prim=event` and threads 3,4).

**Fix:**

- First look for a cycle in the wait-for graph of mutex/join waits among window threads (holder
  neither idle nor complete). Report it as a deadlock regardless of other threads' stalls.
- Otherwise, if some threads stall, at least add the cycle's description to the stall reason.

## Minors

- **m1. `#K` on `at=` end points.** The count does not include the thread's pending action at the
  opening. `scene_point_watch` primes `lastSeq`, so the first look has `seg=false`. So `at=L#2` stops
  at the 3rd arrival at L when the thread is at L at the cut. Holds and `run_until` count the
  current pending action (`c.first`). Either document it ("arrivals after the window starts") or set
  `first` on the first look. The `ora3`/`ora4` runs on loopr.c show the difference.
- **m2. `end=` warnings are dropped.** `scene_parse_ends(..., NULL, 0)` drops them. So
  `end=reader:return=nosuchfn` is accepted silently: the thread runs to its end, and the claim says
  "to these end points (reader: return=nosuchfn)". `hold` gives "no symbol matches 'nosuchfn'".
  Return the warning in the window reply.
- **m3. Misleading error for an unknown atom.** `end=reader:retrun=get` gives "give each end as
  THREAD:POINT". It should name the unknown atom and list the valid ones.
- **m4. "needs" guesses for spin waits.** For spin/AWAIT stalls, "needs" lists every idle thread
  (e.g. mspin.c: "needs thread 1 2" when no frozen thread ever writes `fl`, and -g calls it a
  deadlock). Word it as "waits for a write no running thread makes: a frozen thread, or a deadlock
  among window threads".
- **m5. The claim does not mention stalls.** `claim` and the CLI "exhaustive" say nothing about
  stalled executions. Example: rmw.c with `--window-threads=1,3,4` gives
  "complete 0 ... stalled 36", then "exhaustive". Add "N stalled (explored only up to the stall)" to
  the claim.
- **m6. Oracle coverage.**
  - Stalled executions are never compared (see above; adopt the ora2 projection).
  - End points are only `at=FILE:LINE`; add `read()==V`, `#K` and `return=` variants (ora3).
  - With main as a window thread and a thread frozen, the comparisons are vacuous.
- **m7. fork-replay.sh now fails.** It includes `.cc` sessions, and session-scene-ht.cc's
  `expect via=kept` cannot hold under `--window-replay` (pre-existing). Mask `via` for the replay
  run, or drop that expect. The author's "23/23" does not match the 27/28 this run gives.
- **m8. `--window-at` refusal noise.** `--window-at` with `--window-threads` logs a "no thread
  matches" refusal at every hit of the line before the threads exist.
- **m9. Behaviour change for old saved sessions.** A session saved before B that expects
  `refused=true` for a mutex window now fails, since the window opens. This is intended, but
  doc/session.md should state the default change as a compatibility note.
- **m10. Python errors.**
  - `SessionError` has no `.reply`/`.hint` (design §11 principle).
  - `Session.window()` returns a refused `Window` (`ok=False`) instead of raising. The error surfaces
    only at `explore`.
- **m11. Python socket path.** c11session's socket under a long `TMPDIR` exceeds the AF_UNIX limit
  (pre-existing). Fall back to a short /tmp path.
- **m12. `Bug.explain()` is thin.**
  - `ends` uses `T1:`/`T2:` ids, while everything else uses names.
  - `bug: Abort` has no assertion location.
- **m13. Hidden limit on thread ids.** `window_script_lines` and `endPoint` are limited to ids
  < 256 (documented). The 1 KiB `lines` buffer silently truncates many long end points.

## Constraints

- **Spin and condvar waits cannot be decided.** A spin (or, later, condvar) wait on a value only a
  frozen thread might write is undecidable inside the window. "Stalled" is the honest answer there,
  provided the wording says so (m4).
- **Claims are relative to frozen threads staying put.** Interleavings in which a frozen thread
  moves are not explored (design §13 q1). The docs say so.
- **Condvars are still refused.** Windows with condition-variable operations pending or in the
  prefix are still refused under `--prim=event`. So lost-wakeup bugs are out of a window's reach for
  now.

## LLM-usability critique

**What works:**

- `window threads=... end=...` plus `explore` is a good shape, and the `scope` and `claim` fields
  are exactly what an agent needs to avoid over-claiming.
- Held-thread disambiguation (`writer` → the held writer) is a nice touch.
- Refusals for live atoms and for ends on frozen threads are explained well.

**Weak spots:**

1. **Silent mis-scoping is the main risk.** A typo'd function in `end=` (m2), or `#K` meaning
   something other than what a hold means (m1), gives an "exhaustive" claim over a scope the agent
   did not intend. An LLM will not notice. Warnings must be in the reply, next to `claim`.
2. **"exhaustive" next to "stalled N" invites a wrong conclusion.** The claim should carry the stall
   count. When everything stalled, the reply should lead with "nothing reached its end; add X to
   threads=". It should not lead with "exhaustive".
3. **Stall reasons should say when the answer may be a deadlock** (m4, M2). Today an agent that
   obeys "add the needed thread" will eventually find it, but only after extra round trips.
4. **The claim string is long, because full thread names repeat 3–4 times.** Short ids plus the
   `scope` map would read better. Mixed `T1:` ids in `ends`/`reads` versus names elsewhere force the
   agent to cross-reference `names`.
5. **Python.**
   - `Window`/`Result` as dict subclasses with properties are natural, and `res.counts`,
     `res.frozen` and `res.claim` read well.
   - A refused window should raise at `s.window(...)`, with `.reply` and `.hint`, rather than
     returning a falsy object.
   - `Bug.explain()` is a field dump. Until E, at least include the failing assertion's location.
