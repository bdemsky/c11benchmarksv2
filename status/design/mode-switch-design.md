# Randomized execution <-> TruSt windows: revised design

Status: design, rev 2 (2026-12-10).  Supersedes the recommendations of
`mode-switch-audit.md` where they conflict; that audit's inventory
(§1, with file:line) still holds and is referenced as "audit §n".
Code: `wt-next` (branch `next`).

User decisions this design follows:
1. Randomized execution stays fast: it keeps its own encodings, changed only where
   needed.  A switch **converts state in both directions** (option b).
2. **Fork snapshots** at the window start are the mechanism, from the
   start.  Randomized execution is not replayable (unseeded `random()` in `randomsched.cc`,
   kernel timing, no decision log).  Replay is an oracle for small
   deterministic tests only.
3. Randomized execution should follow **RC11 SC**, if that breaks nothing.

## 0. Key choices

* **Restartable primitives.**  Every primitive keeps its durable state in
  a per-object record (convertible both ways) and its in-flight state in a
  per-thread `PrimOp` record (kind, object, phase, arguments).  No local
  variable that matters lives across a scheduling point.  At a switch, a
  thread suspended anywhere inside a primitive drops its pending action
  (unless executed), receives `RESTART`, and re-enters the primitive at
  its recorded phase in the *new* mode.  Then a switch is possible at
  **any scheduling point except between the two parts of an RMW** (at
  most one step of delay).  Threads blocked on mutexes and condvars, the
  common case, are converted, not waited for (§2).
* **Conversion writes and `sync_from`.**  Randomized execution→-g turns randomized execution-only
  primitive state (mutex owner, condvar waiter list, semaphore count,
  thread done) into a model write with an *explicit* hb-past: a
  "conversion write".  -g→randomized execution records, per object, the write whose
  hb-past the next randomized execution acquire must join (`sync_from`).  Both are
  exact: they carry the clock of the real releasing action.  Neither adds
  synchronization that the program did not have (§2.2).
* **Windows are nested fork snapshots** taken at the switch point.  The
  randomized execution process becomes the window parent W.  Each window execution is a
  child of W, and W keeps the window start as a checkpoint.  A verified
  experiment shows a pre-fork thread that finishes in a fork child does
  **not** run its TSD destructor: the child process silently `exit(0)`s.
  Pre-fork helper joins hang.  Both are fixed before anything else (§6).
* **window→randomized execution** replays the chosen end-state graph from W's snapshot.
  This is ordinary -g replay, as deterministic as -g itself; it is not a
  randomized execution replay.  The replaying child then flips to randomized execution and continues.
  Keeping end-state processes alive is an option (§5.3).
* **RC11 SC in randomized execution by restricting rf choices**: keep S = execution
  order, and reject an rf candidate whose new mo/fr edges would put a psc
  edge backwards in execution order.  Programs with no SC events pay
  nothing.  SC accesses without SC fences cost O(|priorset|) per candidate;
  SC fences cost O(T log F) per checked edge.  A randomized execution is then
  RC11-consistent by construction, so its prefix can be adopted (§4).

## 1. Architecture

```
P0 (initial snapshot, fork loop)
 └ E  random execution ── window open at a scheduling point ──┐
                                                            W (fork loop, frozen at window start)
                                                             ├ C1 .. Cn  TruSt window executions
                                                             └ C' replay end state k, flip to random
                                                                └ W2 (next window) ...
```

* Mode: a new global `exec_mode` (Randomized execution, TRUST) replaces the use of
  `trust != NULL` as the encoding switch.  `trust` stays the driver
  pointer.  It is created once and lives in the model heap; it is
  non-NULL in randomized execution too.  The forked-child flag `model_forked_child`
  stays a separate, third mode (audit §1.10).
* A switch is executed by the scheduler, in model context, inside
  `ModelChecker::handleChosenThread` (`model.cc:786`) before the next
  thread is picked.  The Controller requests it (§7).  If `chosen_thread`
  is set (RMW continuation, `model.cc:792-806`), the switch waits one step.
* Switch procedure (both directions):
  1. convert global state (§3) and primitive objects (§2);
  2. for each thread with an active `PrimOp`: if its pending action is
     unexecuted (`seq_number == 0`), delete it; clear `pending`; set
     `restart`; make it schedulable (scheduler enabled, out of the sleep
     set);
  3. randomized execution→-g only: `adoptPrefix` (§5.1), then take the window snapshot
     (§6).

## 2. Restartable primitives

### 2.1 Mechanism

* `struct PrimOp` in `Thread` (snapshot memory, so it is copied by fork):
  `kind`, `obj`, `phase`, `deadline` (absolute virtual monotonic ns, or 0),
  `aux[4]` (mutex pointer, `mygen`, futex `reg`, rwlock progress, bytes
  written), `site` (call site for -g timeouts).  It is set at the public
  entry point and cleared at its return.  Nested primitive calls
  (condvar → mutex; the randomized execution futex → model mutex/cond) use a small
  stack of `PrimOp`.
* Every `switch_thread` call inside a primitive is reached only with the
  phase already recorded.  `switch_thread` returns the sentinel
  `MODEL_RESTART` when `restart` is set.  Each primitive phase loop tests
  for it and returns `RESTART` to the outermost entry.  That entry
  re-dispatches on `phase` with the current `exec_mode`.  Restart happens
  at the **outermost** entry, so an inner restart (the mutex inside a cond
  wait) is resolved by the outer phase.
* No `longjmp` or exceptions: runtime frames hold RAII objects
  (`TrustSite`, `trust.h:443-449`), and programs may `catch (...)`.
* -g blocking stays `ASSUME_FAIL`, but `cds_assume` for a *primitive*
  block (`cmodelint.cc:371-383`, via a new `cds_block()`) may now return
  `RESTART` instead of `ASSERT(0)`.  A user `assume` (positions `assume`,
  `__VERIFIER_assume`, `execution.cc:2873`) is never restartable: after
  -g→randomized execution, a thread blocked on one makes the randomized execution "abandoned"
  (randomized execution's assume semantics).
* CDSPass-generated spin loops are user code, not primitives.  A thread
  -g blocked at a backedge (`cds_spin_end`, `cds_zne_lock`) restarts by
  *returning*: the loop continues and re-reads.  The spin record in the
  program's frame (`cmodelint.cc:437-462`) gets one mode-independent
  format: `rec[0]` = a per-thread effective-write counter kept in
  `ModelExecution` in both modes, `rec[1]` = block region (recorded in
  both modes).  Otherwise -g reads randomized execution's bool as a block region
  (audit §1.7).
* `TrustMark` (-g repeated-timeout history) is rebuilt on restart.  That
  is conservative: a retry loop may time out `-T` more times before it
  blocks.

Quiescence, evaluated.  With the above, the remaining conditions are:

| condition | status |
|---|---|
| between RMW read and write (`chosen_thread`) | defer ≤ 1 step |
| thread in a phase without a restart point | excluded by construction; assert in debug builds |
| pipe/eventfd syscall in progress | lies between RMW parts (`pipe.cc` header): covered above |
| `-m` collection used | windows refused (prefix incomplete, `main.cc:285`) |
| escaped channel with a live peer process | windows refused (§6, F6) |
| prefix not RC11-certified (SC give-up, §4) | windows refused |

So yes: a switch is possible at essentially every scheduling point.

### 2.2 Conversion writes and `sync_from`

* `ModelExecution::conversionWrite(loc, size, value, mo, ClockVector *cv,
  thread)`.  It appends an `ATOMIC_WRITE` attributed to `thread` with
  clock `cv` and a fresh seq number, mo-after every write to `loc` (edges
  from each mo-maximal write), and sets memory.  The thread is the one
  whose action really released the state (last unlocker, the finisher).
  Its event identity in the -g graph is `(ctid, idx)` appended to that
  thread, as the prefix is fixed.  For a waiter-group word with several
  contributing threads, `thread` = the model/init thread and `cv` = the
  join of their wait actions' clocks.  That join synchronizes no more than
  the condvar's mutex already did.
* `sync_from` (per object, -g→randomized execution): the mo-latest write of the object's
  -g word(s).  The next randomized execution acquire on the object calls
  `synchronize(sync_from, curr)` and clears it.  It is used where the
  randomized execution encoding synchronizes through something other than the word:
  `get_last_unlock` (mutex), the `waitq` model mutex (futex, semaphore).
* **Sealing**: randomized execution's rwlock/pipe invariant "every write of the word is
  an RMW, so an RMW reads the latest" (`pthread.cc:504-523`,
  `pipe.cc:700-707`) breaks if a window left plain stores unordered in mo.
  At -g→randomized execution, every primitive word with more than one mo-maximal write
  gets a sealing conversion write (value = memory, cv = the release clock
  of the last executed maximal write).

### 2.3 Per primitive

For each primitive: **F** = randomized execution state, **G** = -g state,
**F→G** / **G→F** = the conversion, **Parked** = what a suspended thread
does after the switch, **Loss** = what is lost or unsound.

**Mutex (normal), spinlock** (`mutex.cc`, `pthread.cc:160-283`)
* F: `snapmutex` state `locked` (owner), `lock_count`; waiters = threads
  with a pending, unexecuted `ATOMIC_LOCK` (disabled until unlocked);
  hb = `get_last_unlock` + `synchronize` (`execution.cc:839-870`).
* G: word (in `pthread_mutex_t` / `pthread_spinlock_t`, or `state.word`
  for mutexes made in randomized execution; either address is stable in all window
  children); `locked` is also kept (`mutex.cc:95`).  Waiters: a failed CAS
  read in the graph plus a pending `ASSUME_FAIL`.
* F→G: `conversionWrite(word, locked?1:0, release, cv(last unlock or the
  owner's lock), last unlocker)`.
* G→F: `locked` is already correct; `sync_from` = mo-latest word write.
  Add a `last_release` field (a slight randomized execution change): randomized execution's unlock
  sets it, and lock synchronizes with it.  That replaces the list walk of
  `get_last_unlock`.
* Parked: restart `lock()` from the top.  F→G: the CAS fails and the thread
  blocks (or succeeds if the lock was freed).  G→F: a pending
  `ATOMIC_LOCK`.
* Loss: none.  The failed-CAS read left in the -g history is an extra read
  of the lock word that the program never sees.

**Recursive, error-checking, static-initializer kinds**
* F = G: `lock_count`, `type`, `locked` (`mutex.cc:85-88`,
  `pthread.cc:145-175`).
* Conversion: none.
* Parked: as normal (a nested lock never parks).

**Trylock**: never parks, so nothing to restart.

**Timed lock** (`pthread.cc:293-325`)
* F: try-loop + `model_retry_pause` (pending `THREAD_SLEEP`).
* G: `trust_timeout`.
* Conversion: `deadline` is kept in `PrimOp`.
* Parked: restart the loop.
* Loss: -g timeout history (conservative).

**Condition variable** (`conditionvariable.cc`, `execution.cc:880-970`)
* F: `condvar_waiters_map[cv]` = executed `ATOMIC_WAIT`/`TIMEDWAIT`
  actions of waiters not yet notified.  Notified-not-resumed threads have
  `wakeup_state`.  Pending spurious-wakeup timers: sleep set + `time`.
* G: the word (gen, g2, g1w, g1t) and each waiter's `mygen`.  `mygen`
  moves from a local into `PrimOp.aux` (required).
* F→G: `w` = the listed waiters.  Word := (gen 0, g2 = |w|, 0, 0), each
  waiter gets `mygen = 1` and phase WAIT (its mutex is already released).
  Notified-not-resumed threads get phase RELOCK.  Conversion write with
  cv = the join of the listed waits.
* G→F: read the mo-latest word value.  Threads in G2, and in G1 but not
  picked, go into `condvar_waiters_map` (phase WAIT).  Let `g1t` be the
  signals not yet taken and B the blocked G1 waiters: `min(g1t, |B|)` of B
  (a Controller choice) get `wakeup_state` and phase RELOCK, and the rest
  stay waiting.  Threads past their taking CAS are already in RELOCK.
* Parked: a WAIT-phase thread restarts its wait loop in the new mode,
  without re-joining and without re-unlocking.  A signaller blocked in -g
  "wait for G1 to take its signals" (`conditionvariable.cc:93-97`) has
  not CASed yet, so restarting `notify_one` in randomized execution sends one fresh
  notify.
* Loss: randomized execution's pending spurious-wakeup timers are dropped (POSIX allows
  never waking spuriously).  Randomized execution waiter order is irrelevant
  (`selectNotify` is random).  Timed waiters keep `deadline`.  Under -g a
  deadline is abstract, so -g explores more outcomes; after G→F an expired
  deadline times out at the next step.  Lossless otherwise.

**Futex** (`sysfutex.cc:200-372`)
* F: `waitq` per address (waiters, signals, plus an internal model mutex
  and cond), **allocated in the model heap**.  Slight randomized execution change:
  allocate it with `snapshot_calloc` so that fork restores it, and park
  the thread through a `FUTEX` `PrimOp` with `picked`, not through the
  nested model cond.
* G: wake word `futex_seq[h]` and per-ctid `futex_wakes`; the waiter's
  `reg` (a local today; move it to `PrimOp`).
* F→G: picked waiters get phase DONE (return 0).  Unpicked waiters get
  phase REGISTERED with `reg` := the current wake-word value.
* G→F: a waiter whose `reg` differs from the mo-latest wake-word value
  was woken: phase DONE.  Otherwise it is registered in `waitq` (phase
  REGISTERED).
* Parked: restart at phase.
* Loss: none.  Futex waits may wake spuriously, so any extra return 0 is
  legal.  Reading the *latest* wake word is always a coherent choice for
  some execution.

**Semaphore** (`sysfutex.cc:429-580`)
* F: plain count in `sem_t` under the `waitq` mutex.
* G: the same word, accessed by seq_cst model atomics.
* F→G: conversion write (SC, value = memory, cv = the clock of the
  waitq-mutex's last unlock).
* G→F: `sync_from` = mo-latest count write.
* Parked: restart `sem_wait` from the top.  The count in memory is the
  latest in both modes.
* Loss: none.

**Barrier, once, `__cxa_guard`** (`pthread.cc:386-404`, `924-1026`)
* F = G: words that are model atomics in both modes.  Waits differ:
  `prim_wait` (model futex) vs assume, and `sched_yield` (guard).
* Conversion: none (the words have mo history in both modes); seal at
  G→F if needed.
* Parked: restart the wait loop (it re-reads).  Barrier keeps `old` (its
  arrival ticket) in `PrimOp`.  A once initializer is user code running
  from inside `pthread_once` (phase INIT), not a wait: it is never
  restarted.
* Loss: none.

**rwlock** (`pthread.cc:409-760`)
* F = G: 12 words.  F uses exchanges and `fetch_add(0)`; G uses
  stores/loads.
* F→G: none.
* G→F: seal every word with several mo-maximal writes.
* Parked: restart at the phase.  A writer records the words taken so far
  (`aux` = next index) and whether it has marked HELD or WAITING+i.
  Readers restart their attempt loop.
* Loss: none.

**Thread join** (`execution.cc:1062-1075`, `sysfutex.cc:772-850`)
* F: `THREAD_JOIN` action enabled once the target completes (same in G);
  tryjoin/timedjoin use `is_complete`.
* G: adds `tj_done[ctid]`.
* F→G: for each finished thread, `conversionWrite(tj_done[c], 1,
  release, cv(finish), that thread)`.
* G→F: nothing.
* Parked: a pending `THREAD_JOIN` is mode-independent and is not
  restarted.  Timed or try joins restart.
* Loss: none.

**Sleeps, yields, timed waits generally**
* `THREAD_SLEEP` is one action in both modes, with an absolute deadline.
* Clock conversion (§3.3) keeps deadlines meaningful.
* After G→F, a sleeper whose deadline has passed wakes at once.

### 2.4 fd model (`pipe.cc`, `epoll.cc`)

| item | F | G | conversion and parked threads | loss |
|---|---|---|---|---|
| channel word (`chans[]`) | RMW-only writes; probe = RMW | probe = load | word history valid both ways; seal at G→F | none |
| blocked read, full write (`pipe.cc:721-743`, `925-945`) | futex wait on `chan_gen` | assume on the word load | restart from the loop top; a write of more than `PIPE_BUF` bytes keeps bytes done in `aux` | none |
| poll/select/epoll waits (`epoll.cc:93-132`) | slices on vclock | timeout rule | restart with `deadline` from `PrimOp` | -g timeout history |
| kernel vs word mismatch | escape | prune | policy only | — |
| escaped/external flags | same struct | same | none | — |
| kernel buffers, epoll instances | — | — | not convertible: shared by forks; §6 F5 | **unsound until F5** |

## 3. Non-primitive state at a switch

### 3.1 ModelExecution

No conversion: action lists, `mo_graph`, clock vectors, `thrd_last_*` and
`pthread_map` are built by the same code in both modes.  Exceptions:
* `obj_last_sc_map` (randomized execution S): after G→F, rebuild it from the
  execution order of SC writes.  §4 makes it consistent.
* `thrd_writes/reads`, `Thread::yield_*`, `cas_spurious`: maintained only in
  randomized execution.  Maintain them in both modes (one increment per action) so that
  G→F has current values.
* Mixed-width forgetting (`check_access_width`) is randomized execution-only.  -g has
  no mixed-width handling: windows over mixed-width locations are
  unsupported (warning).  This is an open issue, not a switch issue.
* `-m`: forbidden in sessions that may open windows.

### 3.2 Threads and ids

* Canonical ids: at adoption, ctid := runtime id for every prefix thread.
  `allocCtid` (`trust.cc:1989-2006`) starts above the largest prefix id.
  This makes randomized execution's runtime-id indexing and -g's ctid indexing of
  `tj_done`/`futex_wakes` agree.
* Finished threads: -g keeps their helpers until the execution ends;
  randomized execution frees them (`model.cc:513`).  In any process that is not the one
  that created the helper, freeing must not join (§6 F2).
* Window→randomized execution: threads stopped by stop conditions become schedulable.

### 3.3 Clocks

Randomized execution: `vt_now` (`execution.cc:304-344`).  -g: per-thread porf Lamport
time (`trust.cc:1187-1244`).
* F→G: `vtBase` such that each prefix thread's clock = `vclock()`.
* G→F: `vt_now` := max thread clock.

Deadlines are absolute in both modes.

### 3.4 Liveness

-g's counters (`nWrites/nEff/iterWrote/to*`) start fresh at adoption
(`iterWrote` = "wrote", which is conservative).  The -g event bound `-b`
counts window events only.  Randomized execution's deadlock check (`is_deadlocked`)
and -g's `blocked_is_deadlock` need no conversion.  A window stop is
never "blocked" (§5.2).

### 3.5 Races

The shadow memory is common.  `RaceSet` (model heap) dedups across all
processes, which is intended.  -g makes a race a buggy execution; randomized execution
prints it.  No conversion.

## 4. RC11 SC in randomized execution

Today randomized execution implements C11 29.3 with S = execution order
(`obj_last_sc_map`, `get_last_seq_cst_fence`, `execution.cc:1572-1583`,
`1862-1883`, `2010`).  That can produce executions RC11 forbids: C11's SC
fences are weaker than RC11's `psc_F`, and the mo edges forced by non-SC
reads of stale SC writes are not checked against S.  Such a prefix would
make every window execution fail `SCCheck`.  It also misses RC11-allowed
outcomes whose S contradicts hb, which is acceptable incompleteness for
randomized execution.

### 4.1 Options

* **Lazy psc in randomized execution** (-g's `SCCheck`, `trust.cc:1589-1627`).  It is
  exact for "some S exists", but each check rebuilds the graph of all
  SC-relevant events: O(n) per candidate, and up to O(n²) inside the
  check.  Randomized runs reach 10^5 to 10^7 events.  **Rejected** except as
  a debug validator.
* **Restriction with S = execution order (chosen).**  S is a total order
  on SC events and fences.  psc is acyclic if psc ⊆ S.  hb, sb and rf
  edges always point forward in execution order, so only *new mo and fr
  edges that point backwards* can break it.  They arise when a read
  chooses rf (`r_modification_order`'s priorset edges `p → rf`, and fr
  edges `r → w'` for each write w' mo-after rf), and in principle in
  `w_modification_order`, which is checked the same way.

### 4.2 The check (for a backward mo/fr edge a → b, b executed before a)

* `L(a)` = seq of a if a is SC, else the max seq of SC fences hb-before
  a.  Use per-thread sorted SC-fence lists and a's clock vector:
  O(T log F).
* `R(b)` = seq of b if b is SC, else the min seq of *executed* SC fences
  hb-after b.  Fences that execute later lie after a and cannot violate.
  Computed by binary search over each thread's fence list on
  `cv[tid(b)] ≥ clock(b)`: O(T log F).
* `psc_base` violation iff `L(a) > R(b)`.
* `psc_F` (`F1 hb x eco y hb F2`) through chains of edges.  Keep, per
  write, `Lmax` = the max `L` over its eco-predecessors.  Propagate it
  only when a backward edge is added; this is bounded by the writes
  mo-after the target, and capped at K = 64.  Beyond the cap, reject the
  candidate (conservative).
* Fast paths:
  * no SC fence executed and the read is not SC: only SC-to-SC edges
    matter, an O(1) seq comparison per priorset/fr edge;
  * no SC event at all: nothing (as `scEvents == 0` in -g).
* If every candidate is rejected (possible when unordered SC writes are
  both maximal): take the C11 choice, count an "SC give-up", and mark the
  execution not certified.  Windows refuse uncertified prefixes.
* Validator: `-Y` runs `SCCheck` on the complete execution every N
  executions (debug; this is O(n²)).

### 4.3 Cost and regress impact

* Cost: zero for programs without SC (most randomly executed benchmarks use acq/rel
  or locks).  Small for SC accesses without fences.  O(T log F) per
  backward edge with SC fences.
* Regress tests whose randomized execution lines involve SC (`grep` of seq_cst and
  fences):
  * `pass-seqlock-fence-bug{,2}.c` (`-x200` must hit the assertion; the
    bug needs a fence-related weak behaviour, which RC11 allows since -g
    finds it, but whether S = execution order still allows it must be
    measured).  Today its `-x200` line passes.  Its `-g` line timed out at
    60 s in my run on this machine, apparently before this change.
  * `pass-seqlock-fence.c` (`-x50`, no bug): can only lose behaviours.
  * `perf-sc-store-array.c` (`-x1`, cost).
  * `sem-sb.c` (randomized execution semaphores run under a mutex: unaffected).
  * `fd-fork-child-sync.cc`.
  * `test/trust/compare.py`'s internal check "randomized execution ⊆ TruSt" may change
    only towards agreement.

## 5. Windows

### 5.1 randomized execution → window: prefix adoption

`TrustDriver::adoptPrefix` walks `action_trace` in seq order (a
linearization of porf) and calls `beginAction`/`endAction` in an *adopt*
mode:
* `revisitable = 0`, `curNew = false`: no `ReadAlt`, no `calcRevisits`;
* `rf` = the stamp of `reads_from`;
* a merged RMW yields RMWR + RMWW, a failed CAS a read, materialized NA
  stores `TK_NAWRITE`;
* it fills `execAct`, `porf`, `seqR/seqW`, `thrEv`, `minReader`, `locTab`,
  ctids (§3.2), `scEvents`, and clocks (§3.3); `replayLeft = 0`.

Then the window snapshot is taken (§6).  The result is saved as the
*adoption image*: the per-execution driver fields, copied into the model
heap and restored at each window child's start.

Guarantees:
* Prefix events are never revisited or deleted: `maximalExtension` fails
  on a non-revisitable event (`trust.cc:1861-1865`), and `calcRevisits`
  stops at the first prefix read (newest first).
* Prefix writes stay rf candidates (`obj_wr_thrd_map`).

Cost: `SCCheck` per SC read includes prefix SC events.  Optional: fix the
prefix part of S to execution order.  That adds edges, speeds the search,
and loses only window behaviours that need a different S on the
already-fixed prefix.

### 5.2 Stop conditions and completion

* Per thread: N more events; the pending action's `position` matches
  `file:line`; function return (`cds_func_exit`, `cmodelint.cc:577`; its
  pass support must be checked); finish.
* Checked at each scheduling point in both modes.  The same mechanism
  serves `run_until` in randomized execution.
* A stopped thread is skipped by `selectThread` (`trust.cc:412`) and by
  the randomized execution scheduler.
* A window execution is complete when every thread is stopped, finished
  or blocked with nothing runnable.  `finishRunExecution`
  (`model.cc:562-583`) classifies it.  `blocked_is_deadlock` treats a
  stopped thread as not blocked.
* Rollback goes to the window's snapshot id: `snapshot` becomes a stack
  (`model.cc:200-218`).

### 5.3 window → randomized execution

* Exploration records the window-event graph of each complete (and, on
  request, blocked or buggy) execution in the model heap, with an
  outcome summary.
* `continue(k)`: W forks C'.  C' restores the adoption image, sets the top
  frame to graph k, and replays it (`selectThread` replay branch,
  `trust.cc:438-456`).  At `replayLeft == 0` it runs the G→F switch
  (§1, §2) without ending the execution, and explores randomly on.
* W stays as a checkpoint: `restore(window)` forks a fresh child.
* Alternative (exact for nondeterministic programs, costs a process per
  kept state): a window child that reaches an end state the Controller
  wants to keep forks a *keeper* that blocks on a shared-memory futex,
  then exits so that exploration continues.  `continue(k)` releases keeper
  k and kills the others.

## 6. Fork snapshots

Order of the fixes: F1–F4 make windows work for programs without fds;
F5–F7 are for fd programs.

* **F1. Nested fork loop.**  At a switch point (inside `switch_thread`,
  model context), create a *new* context and stack running `fork_loop`.
  `private_ctxt` is one static (`snapshot.cc:70`).  Keep a stack of
  rollback ids.  The id protocol already handles nesting
  (`snapshot.cc:210-225`): rolling back past W makes W exit.  Window
  children re-arm timers as today.
* **F2. No join of pre-fork helpers.**  Verified hang (glibc 2.43,
  standalone test): joining, in a fork child, a pthread created before
  the fork blocks forever.  Record the creating pid in `Thread`; in other
  processes `freeResources` (`threads.cc:453-461`) only marks the thread
  freed.
* **F3. Explicit thread finish (TSD experiment, done).**  A thread
  created before a fork and resumed in the child (fs base switched,
  `setcontext`, as C11Tester does) returns from its start routine.
  Result: its TSD destructor does **not** run in the child, and the child
  process exits with status 0 (glibc's last-thread exit).  The parent
  ran the destructor normally.  In C11Tester that means
  `tlsdestructor` (`threads.cc:320-335`) never sends `THREAD_FINISH`, and
  the window child silently ends: W's fork loop sees status 0 and exits.
  Fix:
  * in `helper_thread`, after `thread_startup` returns, run the finish
    path explicitly (`trust_thread_done`, `switch_thread(THREAD_FINISH)`,
    which never returns) instead of returning into glibc;
  * `pthread_exit` of a thread created in another process does the same,
    rather than `real_pthread_exit`;
  * C++ `thread_local` destructors (`__call_tls_dtors`) must be called
    explicitly there;
  * keep TSD as the path for threads created in the current process.
* **F4. Model-heap state that is per execution**: save at window open,
  restore at each child's start (`WindowBase`): `ModelChecker`
  `curr_thread_num`, `chosen_thread`, `checkfree`, `collect_step`,
  `break_execution` (`model.h:83-95`); the driver adoption image;
  per-window statistics.  The `waitq` move (§2.3) removes the sysfutex
  case.
* **F5. Kernel channels.**  Every modelled pipe and eventfd is a kernel
  object shared by W and all children, *empty or not*: a child that writes
  and exits leaves data for the next.
  * At window open, W drains each channel into a model-heap buffer and
    refills its own copy.
  * Each child, at start, recreates each channel (`pipe2`/`eventfd` with
    the saved flags, `dup2` onto every fd mapped to it, `fd_chan`) and
    refills it.  The eventfd counter is restored by a write.
  * epoll instances are recreated from the `epoll_ctl` list (`epoll.cc`).
* **F6. Other descriptors.**  Restore all seekable offsets per child
  (generalize `save_input_offsets`, `snapshot.cc:124-160`, to every fd).
  Writes to files persist across children (warn).  Refuse a window if an
  escaped channel has a live peer process, or a socket is used inside the
  window.
* **F7. Program output.**  Each child opens its own tmpfile
  (`common.cc:87-110`) seeded with W's prefix output, so that buggy
  window executions print the full output.

Outside every snapshot (model heap or protocol): the `TrustDriver`
exploration stack, `seenHashes`, recorded end-state graphs, statistics,
window registry, and the Controller and its connection.  The connection
fd is opened before P0's snapshot and used with raw `read`/`write` only
(no `FILE*` buffers in process memory).

## 7. Controller interface and protocol

```
class Controller {            // model heap; survives rollbacks
  virtual Thread *pickThread(ModelExecution*, const ThreadSet &runnable,
                             const ThreadSet &wakeable) = 0;
  virtual ModelAction *pickRF(ModelAction *read, const ActVec &feasible) = 0;
  virtual bool pickBool(ChoiceKind, ModelAction *at) = 0;  // weak CAS,
                       // timeout, spurious wakeup, notify victim, G1 pick
  virtual void onAction(ModelAction*) {}
  virtual SwitchReq poll(ModelExecution*) { return NONE; } // per step
  virtual bool onExecutionEnd(ExecStatus) = 0;
};
```

* **Random** = today's `RandomScheduler` plus the writes-first and CREATE→child
  heuristics (`model.cc:531-547`, `execution.cc:2253-2265`).  It keeps the
  lazy rf filter as a fast path.  The RNG is seedable; this gives no
  determinism promise, because kernel timing remains.
* **Trust** wraps `TrustDriver` (`model.cc:271`, `execution.cc:738`).
* **Script** answers picks and `poll` over the line protocol: `state`,
  `candidates`, `choose`, `step`, `run_until`, `window(stops)`,
  `explore(budget)`, `outcomes`, `continue(k)`, `restore(id)`.
* `poll` is how an LLM opens a window at "this state": it is called at
  every scheduling point, and a stop condition or an explicit `window`
  request returns SWITCH.
* The Python client wraps the protocol (one session = one P0 process tree).

## 8. Order of work

Each step ends with the regress suite (`test/regress/run.sh`, both
randomized execution and `-g` lines) unchanged unless stated, and the GenMC comparison
(`test/trust/compare.py`) unchanged.

1. **Mode flag + Controller.**  `exec_mode`; the driver exists in both
   modes; Random/Trust controllers; seeded RNG.  *Accept*: regress
   identical; GenMC counts identical.
2. **Fork snapshot core (F1–F4)** with a debug command `--fork-at=N:K`.
   It forks K randomized execution continuations at event N and checks that each child
   finishes threads created before the fork, including `pthread_exit` and
   `thread_local` destructors.  *Accept*: K children complete (not a
   silent exit 0); W's statistics count K; no hang.
3. **Pure-atomics randomized execution→window.**
   * `adoptPrefix` and ctid/clock conversion;
   * unified spin records (§2.1);
   * stop conditions (N events, finish);
   * a window is refused if any primitive object exists or SC is used.

   *Accept*:
   * window at N=0 gives the plain -g counts on the GenMC corpus (atomics
     subset);
   * oracle: for litmus tests, complete window executions = full -g
     executions whose first N events (thread, idx, rf) equal the adopted
     prefix;
   * a stale (non-mo-latest) prefix write is read in some window
     execution.
4. **Pure-atomics window→randomized execution** (§5.3).  *Accept*: a test whose assertion
   needs one window outcome then a later interleaving is found by
   randomized execution→window→randomized execution; three nested windows in one run work; clock
   monotonicity across switches.
5. **Line protocol + Python client** for steps 3–4: `run_until`,
   `window`, `explore`, `outcomes`, `continue`, `restore`.  *Accept*: a
   scripted session on a lock-free queue (atomics only) runs end to end;
   the client can list window outcomes and continue from each.
6. **RC11 SC in randomized execution** (§4) and the `-Y` validator; windows allowed for
   SC programs.  *Accept*: regress unchanged (the measured SC files above
   in particular); `-Y` reports no violation on the SC litmus set and the
   regress SC files; randomized execution throughput on a no-SC benchmark unchanged.
7. **Restartable framework + mutex/spinlock** (§2.1–2.2): `PrimOp`,
   `MODEL_RESTART`, `conversionWrite`, `sync_from`, sealing; mutex
   variants, trylock, timed lock.  *Accept*:
   * a window opened while T1 holds a lock and T2 is parked on it finds the
     -g outcomes (oracle as in step 3);
   * -g→randomized execution with T2 parked: T2 gets the lock after T1's unlock;
   * no false race on data protected by the lock across both switches.
8. **Condition variable.**  *Accept*:
   * the lost-wakeup test across a switch (bug still found in -g);
   * randomized execution→-g with one notified-not-resumed and two waiting threads;
   * -g→randomized execution with `g1t > 0` and blocked G1 waiters;
   * a timed wait spanning the switch.
9. **Futex and semaphore** (move `waitq` to the snapshot heap, `FUTEX`
   PrimOp).  *Accept*: libstdc++ `atomic::wait`, `std::counting_semaphore`
   and `sem-sb` across switches; a waiter woken just before G→F returns.
10. **Barrier, once, `__cxa_guard`, rwlock (writer progress), joins,
    sleeps.**  *Accept*: switch tests per primitive, with a parked thread
    in each phase.
11. **fd programs (F5–F7)** and restartable pipe/poll waits.  *Accept*:
    * a window opened with buffered pipe data: every child sees the same
      bytes;
    * a child that writes without reading does not affect the next;
    * the eventfd counter is restored;
    * output printed in the prefix appears in each buggy child's report;
    * a window with an escaped live peer is refused.
12. **Interactive tools**: `candidates` with exclusion reasons, `explain`,
    outcome summaries per window (mcp-interface.md §3.2–3.4, §7).

## 9. Open risks

* Phase coverage: every `switch_thread` call inside a primitive needs a
  recorded phase.  A debug assertion (`PrimOp` active ⇒ phase set since
  the last side effect) is the guard; missing cases show up as switch
  tests failing, not silently.
* §4's `Lmax` propagation cap K may reject legitimate behaviours in
  fence-heavy programs.  Measure on `pass-seqlock-fence-bug`.
* `SCCheck` cost over long prefixes with SC events (§5.1).
* glibc internals after fork for pre-fork threads (F3) beyond TSD:
  thread-local destructors, `__nptl_nthreads`, robust lists.  F3's test
  must cover each.
* Mixed-width atomics in -g are unsupported (audit §1.4).
