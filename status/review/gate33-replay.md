# Gate 33: replay fidelity (TI-24, TI-25, TI-26), replay-fix e7256dc on next 4585d56

Verdict: **one major (M1).** -b no longer stops an execution whose thread loops on a failing CAS. Everything else passes: no SILENT result in 2301 replays, and randomized execution schedules are unchanged.

Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate33/

## Runs

| check | result |
|---|---|
| run.sh, full (CDSPASS=lib-next, 3 shards) | **1142 passed, 0 failed** (baseline 1100) |
| fork-replay.sh | 41 passed, 0 failed |
| window-scripts.sh | 5 passed, 0 failed |
| scene-store.py / store-verdicts.py (TMPDIR=/tmp/g33) | ok / ok |
| bulk replay check (author's bulk.sh, extended as bulk2.sh) | 2301 replays, **0 SILENT**, 0 bug-signature mismatches (details below) |
| randomized execution schedules, base (lib-next = 4585d56) vs fix: -x30 --seed 7, hashes, races and counts, ± --prim=event | identical on 10 programs (msqueue, stacks, cond-signal-one, session-cv-lostwake, cond-reinit, cond-local-twice, script-cv-reuse, memop-memcpy-race, and my multi-race and prefix-race) |
| -g counts, base vs fix, cond-*, prim-event-cv-*, session-cv-*, script-cv-reuse (± --prim=event) | identical |
| GenMC corpus (427 variants of tests/correct) with -g -M genmc -b 8/16/32/64, base vs fix | 1264 same, 11 differ, all only in the **blocked** count (complete, buggy and pruned unchanged), 99 time out in both; see M1 |

### Bulk check (bulk2.sh)

What it adds to the author's bulk.sh:
- every replay's first `[BUG]` line and its race flag are recorded. Every cross-mode replay that passes (OK or BUGEARLY) is compared with the same-mode replay of the same script.
- a `win` recording mode: `-x20 --window 8 --window-budget 6`, its window scripts replayed in randomized execution.
- three racy programs of my own (progs/):
  - multi-race.c: three distinct races around atomics;
  - prefix-race.c: one race in a window's prefix, a second inside the window;
  - lock-race.cc: races before and after a mutex/condvar handshake.

  Each runs with and without --prim=event.

| direction | OK | BUGEARLY | ERR | TIMEOUT | SILENT |
|---|---|---|---|---|---|
| randomized execution->randomized execution | 546 | 0 | 0 | 0 | 0 |
| randomized execution->g | 1 | 0 | 539 | 6 | 0 |
| g->randomized execution | 79 | 45 | 282 | 0 | 0 |
| g->g | 406 | 0 | 0 | 0 | 0 |
| win->randomized execution | 397 | 0 | 0 | 0 | 0 |

- The only signature differences are deadlock wordings: -g says "(every thread is blocked, and ...)", randomized execution doesn't.
- g->randomized execution replays that end in a race -g did not report all diverged first, or follow a pruned or blocked -g execution. All of them are ERR.
- Races in window prefixes stay non-bugs: window scripts say `mode random` and `window S`, and `race_is_bug` is false there. Races inside a window replay as the same `[BUG]`: 26 win replays carry races, all OK.
- A session `continue` into a racy window execution reports `"race"` with `ended:false`.

## Major

### M1: -b no longer cuts off an execution whose thread loops on a failing CAS; -g never ends

Introduced in trust.cc:656 (`... && kind != TK_RMWR`). Every RMW read part, including a CAS that fails and so has no write part, is exempt from the bound check. A thread whose loop body has no instrumented event other than a failing CAS never triggers the cut-off. The spin bound does not catch it when the loop's local state changes.

Reproducer: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate33/bnd/casloop.c

```c
atomic_int x = -1;
void *t(void *a) { for (int i = 0; ; i++) { int e = i; if (atomic_compare_exchange_strong(&x, &e, i + 1)) break; } return 0; }
int main() { pthread_t a; pthread_create(&a, 0, t, 0); pthread_join(a, 0); return 0; }
```

| | -g -b 50 | -g -b 1000 |
|---|---|---|
| base (lib-next) | cut off, blocked 1, 0.02 s | cut off, blocked 1, 3.2 s |
| fix | killed at 30 s (no output) | killed at 30 s (no output) |

-b is the documented remedy that -g's own warning names ("non-terminating loop?; see -b"). The same mechanism changes bounded counts in the corpus. For saver/spin-cas-res0.c, blocked goes 317/569/757 → 946/946/946 at -b 16/24/32: the bound stops mattering. Smaller changes appear in dq, dq-opt, buf_ring, mutex, lock-nested, barrier3, barrier4 and weak-cas-treiber.

A common CAS spinlock (`e = 0` reset each iteration) and a backoff loop with a plain store still terminate: the spin bound or the store's event catches them.

Fix: exempt only the one event the RMW's write part needs. For example:

```c
kind != TK_RMWR || (int)f->graph.size() - nPrefix > model->params.trustbound
```

This bounds a failing-CAS chain at N+1 events. Alternatively, defer the cut to the next event that is not the write part. Add casloop.c with `-g -b 50 => cut off by the event bound` to regress.

## Minor (one line each)

- **m1, memory (10x):** pthread_cond_destroy keeps the model cv, so memory grows with the condvars made in one execution. Measured with /usr/bin/time max RSS, base → fix:
  - init/destroy only, -g: 100k cvs 28 → 443 MB; 1M cvs 830 MB. There is a one-time jump of about 380 MB near 10k cvs, then about 0.43 KB per cv. Most of it is race-shadow tables for addresses that are never reused.
  - init/destroy only, randomized execution: 1M cvs 73 MB.
  - with signal, 100k cvs: randomized execution 94 → 246 MB; -g 101 → 598 MB (time 10.5 → 5.6 s).

  Growth is linear, not quadratic. Consider freeing the object and giving a reused address a fresh chain, keyed by a per-address generation.
- **m2:** storage.py's scene state (`_state_rec`, `_end_match`) neither saves nor checks `race`. A scene saved at a racy randomized execution state is not checked for its race on reload, and `bug save` refuses randomized execution races (they are not a "buggy end"). The python session passes the raw field through.
- **m3:** a cursor reply gives only the execution's first race (`first_race_msg`). Later distinct races in the same execution are not in any reply, and stdout prints each only once per process (raceset).
- **m4:** randomized execution that follows a `-g -G` script ends at the first race, but the -G recording went on past it. The replay prints the generic "a bug ended the execution at step N" with no hint about -G. The explanatory text exists only for the reverse direction, and doc/scripts.md §5 already lists "-G past its first bug".
- **m5:** `cut-off` makes an older libmodel reject the script ("unknown directive: 'cut-off'") while the header stays `c11tester-script 1`. The store's build fingerprint covers this; a bare --replay does not. Older scripts without the line parse and replay as before.
- **m6 (pre-existing):** race messages (`bug`, `race`, map bug identity `bid`) contain raw global addresses, which shift when the program is rebuilt. The store's map check would then report the race as "bug gone" plus "new bug".
- **m7:** SState.race is 128 bytes and first_race_msg is 160. No truncation in practice (about 80 characters).

## Constraint: TI-30 (trace-hash-churn -g→randomized execution "trace hash differs") is not a table bug

Reproduced on the fix: -g --prim=event, -b 90000 matches (45002 actions), and -b 100000 and unbounded differ.

I truncated the -b 100000 script (`end stop`, first K steps) and compared the hashes of the -g and randomized execution replays of each prefix. They agree through K=45008 and differ from K=45016 on (bisect: 45000 same, 45008 same, 45016 differ). That is exactly where thread 2 has finished its 15000 iterations and thread 3 starts its first malloc'd mutex and condvar. The number of table entries plays no part.

The cause is thread 3's glibc malloc arena, which is placed at a different address in the two modes:
- thread 3's lock is at 0x7fff64000880 under -g and at 0x7fff98000880 under randomized execution;
- thread 2's arena, 0x7fffa0000880, is the same in both.

The arena is mmap'd after a mode-dependent amount of model memory has been mapped. The trace hash then takes the program's pthread object address raw: `canon` → `trace_hash_addr(p)` → `th_own_addr` → `!owned` → `return v`. "At scale" only means "after another thread ran long enough to move the mmap layout".

This is the documented "per-thread arenas differ" limit (doc/scripts.md §5, trust-many-threads.c), but it is broader than the doc says: any mutex, condvar or atomic in a non-main thread's heap breaks the -g↔randomized execution hash, even when the program never stores or compares addresses.

Options: hash heap objects by allocation ordinal per thread, or reword the doc. The alias table itself (make_room rebuild, dead entries, ordinals) showed no fault.

## Answers to the brief's questions

1. **race_is_bug semantics.**
   - It is true only in -g, and in the first execution of a non-quiet ScriptController following `mode genmc`.
   - Window scripts (`mode random` plus `window S`), sessions (quiet cursor), later executions of -x, and plain randomized execution are unchanged. This is confirmed by identical seeded randomized execution hashes and race reports, the session `random` race counts, and the passing fork-replay, window-scripts, scene-store and store-verdicts tests.
   - No double or missed reports were seen; see m3 for the first-race-only limit.
   - The store does not carry `race` (m2). A racy window execution's map identity includes the race message, with its raw address (m6).
2. **No-delete of cv objects.**
   - Memory: see m1.
   - `trace_hash_forget` on destroy now marks a live object dead. Its address is never reused, so a later lookup would only mint a fresh ordinal; nothing hashes it after destroy. No problem found.
   - TI-30 is the arena issue above, not the table.
3. **RMW-split bound.**
   - Regress passes.
   - Corpus with -b: only blocked counts change, in 11 of about 1520 comparisons.
   - The failing-CAS case is M1.
4. **`cut-off`.**
   - Old scripts parse.
   - -g→randomized execution replays of cut-off scripts end "blocked" with the hash matching (g45000/g90000).
   - Session cursors go on past the end (quiet), as documented.
   - Forward compatibility: m5.
5. **Silent mismatches.** None in 2301 replays, including the multiple-race, in-window and after-switch programs.

No processes were left behind. The bulk scripts and executables were deleted after classification; result files and reproducers are kept in the scratch directory.
