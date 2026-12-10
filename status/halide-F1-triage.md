# Halide F1 triage: all threads blocked in pthread_cond_wait

## Classification: (1) C11Tester bug (two defects, both needed for F1)

* **A. CDSPass** (`c11tester-llvm/CDSPass.cpp`, `chooseInstructionsToInstrument`): plain accesses are
  skipped when `isa<AllocaInst>(getUnderlyingObject(Addr)) && !PointerMayBeCaptured(Addr, true)`.
  The capture check is run on the *access address* (a field GEP, used only by the store, so "not
  captured"), not on the alloca. So stores to fields of a stack object that *is* published to other
  threads are not instrumented. TSan has the same check, and there it only costs missed races.
  In C11Tester it also changes values: an atomic load of the field in another thread cannot see the
  plain store.
* **B. libmodel** (`execution.cc`, `convertNonAtomicStore` → `add_normal_write_to_lists` →
  `insertIntoActionListAndSetCV`): a plain store converted lazily into a `NONATOMIC_WRITE` gets
  `create_cv(NULL)`, so its clock vector holds only its own clock. `w_modification_order` then
  finds no earlier writes that happen before it and adds no mo edges. A later atomic load that
  happens after the plain store can still read an older atomic write that happens *before* the plain
  store (a CoWR violation).

It is not a Halide bug, and not weak-memory behaviour that C11 allows. The read that loses the
wakeup is forbidden by C11 coherence (details below).

## Minimal reproduction
`scripts/halide/repro/f1_escaped_local.c` (about 50 lines, 2 threads, no Halide). `round_()` writes
`n.addr = want` (plain store into a field of a stack struct) and publishes `&n` with a release
store. The worker acquires it, does `__atomic_load_n(&p->addr, RELAXED)`, checks the value, then
`__atomic_store_n(&p->addr, 99, RELAXED)` (like `unpark_requeue` requeueing a waiter) and
release-signals `done`. Round 2 reuses the same stack slot.
Build: `bin/dk bash -c 'cc -O2 f1_escaped_local.c -o f1_escaped_local -lpthread'`.

| pass / libmodel | result (`C11TESTER=-x200`) |
|---|---|
| native | always `ok` |
| stock CDSPass + stock lib | 200/200 abort: `round 2: atomic load read 99, expected 2` (5/5 at -x5) |
| fixed CDSPass + stock lib | 101/200 abort (store now instrumented, but defect B lets 99 be read) |
| stock CDSPass + fixed lib | 200/200 abort |
| fixed CDSPass + fixed lib | 0/200 |

Round 1 passes because the shadow for the slot is still empty, so `hasNonAtomicStore` is true and
the load converts the real memory value. After the worker's atomic store the shadow is marked
atomic. The uninstrumented round-2 store leaves it that way, so the load can only choose among
atomic writes.

## Trace in Halide (`scripts/halide/logs/deadlock_summary_lost_wakeup.txt`, kTrials=2000)
Addresses: `…585450` = `work_queue.mutex` (fast_mutex), `…585498` = `cond.state` of the
`halide_cond_with_spinning` main sleeps on as a job owner (in `worker_thread_stall`), `…5854A0` = its `counter`, `…582B50` = parking-lot
bucket of the cond, `…57FB68` = bucket of the mutex, `7FFFFFFFE750` = `queue_data.sleep_address`
of main's on-stack `queue_data` in `parking_control::park`.

The IR confirms defect A for the runtime: in `parking_control::park` (probe/posix_threads.cds.ll)
`store i64 %1, ptr %9` (`queue_data.sleep_address = addr`), `store ptr null` (`next`) and
`store i8 1` (`should_park`) have no `cds_store` call. The stores into the bucket do.

1. Earlier park by main at the same stack slot. Main's (lazily converted) plain store
   `sleep_address = …498` is read by T15 at #57310 (rf 0 = converted NA write). The broadcast in
   T15 requeues main onto the mutex: **#57311 T15 atomic write relaxed `7FFFFFFFE750` =
   `…585450`**. It then wakes main through the mutex (#57319–57325: `unpark_one(mutex)`, parker
   lock/notify/unlock). Main relocks the parker mutex at #57328, so #57311 hb everything main does
   afterwards.
2. Main, next trial, `halide_cond_with_spinning::wait` → `fast_cond::wait` → `park(cond)`:
   #59936 lock work_queue.mutex, #59937 counter = 0x3ab (unchanged), #59938 acquire bucket
   `…582B50`, (uninstrumented) plain store `queue_data.sleep_address = …585498`, queue append,
   #59940/59941 `validate`: cond.state 0 → `…585450`, **#59942 release bucket**, #59944 unlock
   mutex (`before_sleep`), #59946/59947 parker `pthread_mutex_lock` + `pthread_cond_wait`.
3. Owner T16 broadcasts: #68512 lock mutex, #68513 counter++ (0x3ab→0x3ac), #68514 cond.state =
   `…585450` (rf #59941), `unpark_requeue`: #68515 lock `…57FB68`, **#68516 acquire `…582B50`
   (rf #59942)**, #68517/68518 validate and clear cond.state, #68519/68520
   `make_parked_if_locked` (mutex 1→3, so unpark_one=false), then walks the bucket queue:
   **#68521 atomic read relaxed `7FFFFFFFE750` → `…585450`, rf #57311**. That value is not the cond
   address, so main's entry is skipped and nothing is requeued.
4. #68527–68530: mutex unlock sees parked bit → `unlock_full` → `unpark_one(mutex)` locks bucket
   `…57FB68`, finds no waiter (main is still queued on the cond's bucket `…582B50` under the cond
   address), stores mutex state 0. From then on cond.state is 0 (#68538…), so every later
   `broadcast()` on this cond returns at once. Main never gets a `notify`. It wakes only
   spuriously (#60405, 60633, 61064, 62045: the model's 50% spurious wakeups), sees
   `should_park` still true and waits again. T16 finishes the group and exits (#70553). Workers
   T3/T4/T5 are idle in their own parkers. All threads end up in `wait`, which is the F1 deadlock.

## C11 argument
Main's plain store S (`sleep_address = …498`) is sequenced before its release RMW #59942 on bucket
`…582B50`. T16's acquire RMW #68516 reads from #59942, so S happens before #68521. #57311
happens before S (step 1: T15 → parker mutex unlock #57325 → main's lock #57328 → S). By
write-write coherence #57311 is mo-before S, and by CoWR #68521 may not read #57311. No other write
to that location is concurrent, so the only allowed value is S's (`…585498`, the cond). With it,
`unpark_requeue` moves main to the mutex queue and the mutex unlock wakes it. Halide's ordering
here (queue under the word_lock, relaxed `sleep_address` loads) is sufficient. Defect A makes S
invisible, and defect B would still let #57311 be read once S is visible, because the converted S has
no clock vector covering #57311.

## Tool fixes (worktrees, not merged)
* CDSPass: `/home/bdemsky/mc/benchmarks/wt-halide-llvm`, branch `triage-halide` (of
  c11tester-llvm), commit `fa66163` "CDSPass: skip only stack objects that do not escape". It runs
  the capture check on `getUnderlyingObject(Addr)`. Built at `wt-halide-llvm/build/libCDSPass.so`.
* libmodel: `/home/bdemsky/mc/benchmarks/wt-halide`, branch `triage-halide` (of c11tester),
  commit `356422a` "Give converted non-atomic stores their thread's clock vector": the
  `NONATOMIC_WRITE` gets as parent the store thread's last action with seq ≤ the recorded store
  clock (`get_thread_action_at`), so it inherits that thread's hb knowledge. Base f34cfe5, so it
  does not contain the coordinator's later uncommitted `forget_range` change.
  Note: that change (free/realloc drop histories) does not help here. The reused memory is a
  *stack* slot, which is never freed.

## Halide re-runs (`scripts/halide/triage/`, logs in `triage/logs/`)
Runtime rebuilt with the fixed pass in a separate tree `src/halide/build-c11fix`
(`triage/build_fix.sh`, launcher `triage/rtlaunch_fix.sh`). Test binaries come from
`triage/build_lw2000.sh` (lost_wakeup with the original kTrials=2000, copied from git HEAD, so the
reduced source in src/halide is not touched).

`stock` = the stock libmodel (`c11tester/libmodel.so` at run time; it was rebuilt by the
coordinator during these runs, see the note above), `fix` = `wt-halide/libmodel.so`.
`orig` binary = build-c11 runtime and stock pass. `fix` binary = build-c11fix runtime and fixed pass.

| test | binary / lib | result |
|---|---|---|
| lost_wakeup, kTrials=40 (`triage/thread_pool_lost_wakeup_40_aottest.cpp`), -x20 | orig / stock | 20/20 Deadlock detected (10 s) |
| | orig / fix | 19/20 Deadlock (29 s) |
| | fix / stock | 20/20 Deadlock (11 s) |
| | **fix / fix** | **20/20 bug-free** (118 s, all 40 trials each) |
| lost_wakeup, kTrials=2000, -x20 | orig / stock, orig / fix, fix / stock | 20/20 Deadlock each |
| | fix / fix | no deadlock; still running at the 850 s timeout (each execution now runs all 2000 trials instead of stopping at about trial 14) |
| keep_awake (unmodified), -x3 | orig / stock | 2 Deadlock detected, then the 850 s timeout |
| | fix / fix | no bug reported before the 850 s timeout (inconclusive, because the run is too long; I did not trace keep_awake's deadlock separately, but it has the same shape: every thread's last action is a parker `wait`) |

So both fixes are needed, and with both, F1 goes away in lost_wakeup.

## Consequences for other benchmarks
Defect A affects every instrumented program that publishes a stack object to other threads and
then accesses its fields: on-stack waiter nodes, futex/parking-lot queues, stack-allocated
closures, and so on. Plain stores to its fields are invisible to C11Tester: no race checks, and
atomic loads read stale values. Defect B affects any location that is written atomically and later
plainly (memory reuse, re-initialisation). Results from earlier runs that involve such patterns
should be re-checked with both fixes.
