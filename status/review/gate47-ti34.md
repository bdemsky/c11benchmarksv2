# Gate 47: TI-34 (ClockVector::minmerge counts missing entries as 0)

Diff: wt-ti34, `git diff acd8fe9..ti34` (clockvector.cc, test/regress/window-m-early-thread.c).
Verdict: **PASS. No majors.**

## Checks
1. **Callers and similar code.** `minmerge` has one caller, `computeMinimalCV` (execution.cc:4380). The fix is right both ways: when `this` is shorter, the realloc already pads it with zeros; when `cv` is shorter, its missing entries now count as 0. I found no other "minimum over threads" computation.
   - `merge` (max) skips missing entries, which is correct for a max.
   - `synchronized_since`, `getClock` and `clockOf` treat a missing entry as 0 or "not synchronized".
   - The cvmin users in collection (`collectActions` at 4692/4780/4840/4884, `chainCutHeads` at 4584) go through `getClock`.
   - The TI-14 coherence floor (execution.cc ~3929) is a max starting at -1. Skipping a missing entry there is the same as using 0, because seq numbers are 1 or more.
   - Trust (trust.cc 1579, 3114) uses `getClock`. `oldest_kept_seq` returns 0 in trust mode.
   - I found no other instance of the shorter-vector bug.
2. **Threads covered.** `computeMinimalCV` skips threads that are complete (COMPLETED or FREED). They cannot read any more, and a later joiner gets max(joiner, finished) and still reads only within its own clock. A created but not yet started thread uses its creation action's clock (`get_parent_action`), and that action is kept while the thread is incomplete (execution.cc ~4866). A thread created in the future inherits a live creator's clock, which is at least cvmin. So no initial clock can read a write freed earlier.
3. **New test.** On lib-next: 3 passed, 2 failed. The window with `-m 1 -f 1` gives 3 executions instead of 6, and randomized execution with `-m 1 -f 1` never reads x=1. On ti34: 5 passed, 0 failed.
4. **Memory.** Max RSS with `-m 1 -f 1`, lib-next vs ti34 (both built from the same pass):
   - p1 (3 workers plus main, seq_cst fetch_add, 200k iterations each): 54.2 MB vs 53.1 MB. Without -m: 621 MB.
   - p3 (4 threads, mutex counter, 50k each): 28.4 MB vs 28.4 MB. Without -m: 132 MB.
   - perf-collect-blocked.c with `-r`: 32.7 MB vs 32.7 MB.
   - collect-every-execution.c with `-r`: 42.2 MB vs 42.2 MB.
   - p2/p4 (message passing, consumer created first): 310 MB in both libraries, with or without -m. Collection frees nothing there even on lib-next, so this predates the fix.

   Collection still works and is not measurably weaker.
5. **Full regress.** test/regress/run.sh with CDSPASS from lib-next, 3 shards: 1627 passed, 0 failed.

## Minors
- The test's comment says "6 executions" for the window. That is accurate, but it does not say the expected count without -m is also 6 (the first EXPECT line). Wording only.
- Pre-existing, not this diff: on p2/p4 (`pthread_join`, or a spinning acquire consumer with a relaxed producer), `-m 1 -f 1` keeps RSS at 310 MB. The producer never syncs with the consumers, so cvmin holds their entries back and the spin loads build up. This is a possible later item for the perf log.

## Constraints
- Collection is now (correctly) more conservative when an early-created live thread has not synchronized with threads created later. The later threads' actions stay until it does. This is inherent to soundness and cannot be tuned away.
