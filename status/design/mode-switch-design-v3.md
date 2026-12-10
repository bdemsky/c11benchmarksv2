# Fuzzing <-> TruSt windows on one representation (design v3)

Status: design, rev 3 (2026-12-10).  Research only; no code was changed.
Code: `wt-next` (branch `next`, HEAD 6c88472); all `file:line` are to it.
Inputs: `doc/genmc-mode.md`, `doc/mcp-interface.md`, `mode-switch-audit.md`
("audit §n") and `mode-switch-design.md` ("v2 §n").

Binding decisions: (1) fuzzing speed is preserved; (2) `-g` uses the
*fuzzing* encodings of the primitives, so a switch converts nothing;
(3) a seeded PRNG makes fuzzing deterministic; (4) fuzzing follows RC11
SC if that breaks nothing.

## 0. Key choices

* **One state, and the graph is a view of it.**  `ModelExecution` and the
  primitives' side tables are always the fuzzing ones.  TruSt's graph
  gives each primitive operation a read/write meaning on a per-object
  *chain*.  The driver never edits a side table: every TruSt execution
  re-runs the program from the snapshot, and the fuzzing code rebuilds the
  tables under forced choices (§2.5).
* **Three tiers** (§1).  Only mutexes and condition variables need new
  graph meaning.  Barrier, once, guard, rwlock, the thread-done word and
  the fd channel word are already the same model words in both modes;
  they need one resumable wait (`AWAIT`) and a "read the latest" policy.
  The fuzzing futex and semaphore are library code over a model mutex and
  condition variable, and become explorable when those are.
* **Blocking keeps today's `-g` shape**: a blocked operation is a read in
  the graph (a TruSt-only *probe*), revisited by a later write.  The mutex
  encoding is then event-for-event today's, so GenMC counts hold by
  construction.  GenMC's own "park instead of read" rule is a later
  optimization (§2.4).
* **Seeded PRNG + fixed clock epoch** make a closed fuzz run a function of
  (seed, script).  That gives windows by *seed replay* first (no nested
  fork needed for the first milestone) and nested forks as the speed-up,
  checked against replay (§4).
* **What a switch still does** (§5): build the driver's root frame from
  the prefix; set one clock base; let threads parked in `AWAIT` re-read
  once; freeze the SC order of the past.  No primitive state is touched.

Measured (this machine, `-x1`, two threads): 800k fuzzing mutex actions
take 0.24 s (0.3 us and about 260 B each); 1.2M atomic actions (fetch_add
+ store) take 0.70 s (0.58 us each).  A lock/unlock pair is 2 actions in
the fuzzing encoding and 3 atomic actions in the word encoding, so the
word encoding would be roughly 3x slower in fuzzing.  This supports
decision 2.

## 1. Tiers

| tier | primitives | fuzzing state today | plan |
|---|---|---|---|
| 1 | mutex (all kinds), spinlock, condvar | `mutex_state.locked/lock_count` (`include/mutex.h:15-27`), disabled pending `ATOMIC_LOCK` (`execution.cc:1212-1225`), `condvar_waiters_map` (`execution.cc:886`), `wakeup_state` | chain events (§2) |
| 2 | barrier, once, `__cxa_guard`, rwlock, tryjoin's done word, fd channel word | model atomics on the same words in both modes; only the wait and fuzzing's RMW variants differ (audit §1.2, §1.3) | `AWAIT` + latest policy (§2.6) |
| 3 | futex, semaphore, `prim_wait`, `chan_gen` | `waitq` = model mutex + condvar + counters (`sysfutex.cc:53-110`) | unchanged code over tier 1 (§3.5, §3.6); `prim_wait` and `chan_gen` go away (tier 2) |
| - | create, join, finish, sleep | mode-free actions | policy only (§3.9, §3.10) |

## 2. How TruSt explores a fuzzing primitive

### 2.1 Chains

A *chain object* is a mutex or a condition variable.  Its **chain** is
the sequence of executed actions that changed its state, in execution
order.  Fuzzing already keeps what is needed: releases (`ATOMIC_UNLOCK`,
and waits under the mutex they release) are in `obj_map[mutex]`
(`execution.cc:1729-1731`, `1765`).  Add `mutex_state.last_lock` (the
holder's acquiring action; each release copies it): one pointer store per
lock.  For a condition variable the chain is its executed
wait/notify/leave actions (a per-object list that `ATOMIC_WAIT`/`NOTIFY`
append to; today only the current waiters are listed).

Graph meaning, computed by the driver (`kindOf`, `trust.cc:41-61`, today
maps these actions to `TK_OTHER`):

* a state-changing operation is an **RMW** on the object's location:
  `TK_RMWR` reading its chain predecessor, then `TK_RMWW`;
* an operation that only observes the state is a **read** (`TK_RMWR`
  with no write part, the shape of a failed CAS);
* a release is a **write** (`TK_WRITE`).

One model action can yield several graph events (lock: 2; wait: 3).  The
driver already splits a merged RMW this way (`execution.cc:1279-1291`).

### 2.2 Three invariants

* **I1.**  A state-changing operation is applied to the model only when
  the write it reads is the chain end.
* **I2.**  The side tables equal the state after the chain end.
* **I3.**  Every choice the fuzzing code makes is recorded in the graph:
  an rf, a *pick* (notify victim), or a flag (timeout, spurious).

Fuzzing satisfies I1 and I2 trivially: it always acts on the tables, so
the rf of every chain operation is implicitly the chain end.  It builds
no candidate set and pays nothing.

### 2.3 Candidates and stale reads (TruSt mode, new events only)

`prim_candidates(obj, curr)`: walk the chain backwards from its end and
stop at the first chain write that happens before `curr` (clock-vector
test); raise that bound to the rf of any chain read that happens before
`curr`.  The candidates are the chain writes from the bound to the end.
Because chain order is total and equals execution order, this is exactly
what `build_may_read_from` + `r_modification_order` give today for the
lock word (whose writes are a CAS chain plus the holder's store).  Cost:
as `build_may_read_from`.

The driver chooses (`chooseRF`, `trust.cc:947-1040`, unchanged: default =
largest stamp, a `ReadAlt` per other candidate).  Then:

* **chain end**: run the fuzzing action (`process_mutex`).
* **stale, operation only observes** (a trylock that reads "held"; a
  notify that reads "no waiter"): return that outcome; tables untouched.
* **stale, operation would change state**: it reads a write that another
  RMW already read.  Record the read and a *ghost* write (a `ModelAction`
  with a sequence number that is **not** applied), run `calcRevisits` for
  it, and prune.  This is today's flow for an atomicity violation
  (`execution.cc:1283-1291`, `trust.cc:687-690`), and it is the step that
  produces the other lock orders: the ghost revisits the displaced
  operation's read.

`prim_outcome(op, Q)` (does `op` succeed, block or fail when it reads
chain write `Q`) is computed from the chain, not from a word: for a mutex
it is the type of `Q` (release or acquire).

### 2.4 Blocking

Fuzzing: a thread that cannot proceed has a disabled pending action
(`check_action_enabled`, `execution.cc:1212-1234`; `model.cc:522-526`),
or sleeps in a wait.  That stays the representation in both modes.

TruSt mode adds a **probe**: the driver may schedule a parked thread
once.  That executes a `PRIM_PROBE` action (new type; a read of the
chain, rf chosen as in §2.3, no state change) and marks the thread
*graph-blocked* until the execution ends.  The pending action stays.  A
later chain write backward-revisits the probe like any read
(`calcRevisits`, `trust.cc:1937-1975`).  If the revisited value lets the
operation proceed, the replay runs the real action at that event index
(same kind, `TK_RMWR`).  This is today's "failed CAS read + `ASSUME_FAIL`"
with the same events, so counts (complete, blocked, pruned) are
unchanged.  Check on `pthread_mutex` with two lock/unlock threads: today
`-g -v3` gives 2 complete, 2 blocked and one atomicity prune; the probe
encoding has the same five graphs.

Deadlock: `blocked_is_deadlock` (`execution.cc:2844-2885`) with the
probe as the block region.  A probe that reads the chain end is a true
block; a stale one is a blocked execution.

*Later optimization (park rule).*  GenMC does not keep a blocked lock
read: `removeCASReadIfBlocks` drops it and blocks the thread until the
next write to the lock (`GenMCDriver.cpp:2519-2548`, applied to
`LockCasReadLabel` even with `--disable-ipr`).  That is the fuzzing
representation exactly (no probe, the unlock enables the thread) and
removes the junk blocked graphs.  It needs `applyBackRev` to drop a
revisited read whose new value blocks.  Not in the baseline: the probe
reuses only validated driver paths.

### 2.5 Rebuilding the tables

There is nothing to rebuild incrementally.  A revisit ends the execution;
the next one starts from the snapshot (the initial one, or the window's)
and replays the top graph (`selectThread` replay branch,
`trust.cc:438-456`).  The tables are produced by the same fuzzing code.

Why a replay never violates I1: in a consistent graph each chain write
has at most one RMW reader.  When the replay reaches a state-changing
event X with recorded rf P, every other state-changing event on the
object is a chain ancestor of P or a descendant of X; descendants cannot
run before X (their rf sources are not executed).  So P is the chain end
and the fuzzing action applies.  A replayed observing event takes its
outcome from `prim_outcome(op, rf)`, not from the tables.  A mismatch is
a `prune("replay mismatch")`.

### 2.6 `AWAIT` and "latest" reads (tier 2)

* `cds_await()`: a pending `AWAIT` action placed where `-g` calls
  `cds_assume(0)` for a primitive block (`pthread.cc:350-355`,
  `pipe.cc:736`, spin-assume at `cmodelint.cc:427`) and where fuzzing
  calls `prim_wait`, `fdm_wait` or `sched_yield`.  TruSt: never enabled,
  counted as assume-blocked (`has_assume_blocked`, `execution.cc:518`);
  revisits do the work, so the `-g` event sequence is today's.  Fuzzing:
  enabled once a location read since `block_start` has a newer write
  (`region_reads_latest`, `execution.cc:2761-2805`, computes the
  negation); the thread returns into its retry loop.  All such sites
  already loop and re-read (audit §1.1).
* `prim_load`: a read flagged *latest*.  Fuzzing picks, among the
  feasible candidates, one that no other candidate is mo-after (the last
  executed if several).  This replaces fuzzing's exchange and
  `fetch_add(0)` variants (`pthread.cc:504-523` per audit; `pipe.cc:700-707`),
  so both modes run one code path with plain loads and stores, and fuzzing
  executes fewer actions than today.  TruSt explores every candidate.
* A user `assume` stays `ASSUME_FAIL` (fuzzing: execution abandoned).

### 2.7 Choices that are not rf

* **Pick** (notify victim): an attribute of the notify's write event
  (`TEvent` gets `aux`).  The default is the waiter whose join has the
  smallest stamp; a `TW_PICK` work item per other waiter cuts the graph
  to that event and sets `aux`.  This is the `TW_WEAKFAIL` mechanism
  (`trust.cc:1042-1068`, `2041-2049`, `TEvent::spurious`): alternatives
  are pushed when the event is new or is the frontier of a revisit
  (`trust.cc:961-963`), and
  an event with a non-default pick is not maximal, so no backward revisit
  deletes it (`trust.cc:1876-1883`).
* **Timeout** and **spurious wakeup**: a decision point
  `Controller::pickBool(kind, site)`.  Random controller: the virtual
  clock (`Fuzzer::shouldWake`, `randomizeWaitTime`, `fuzzer.cc:40-70`).
  TruSt: "may time out whenever it would block", bounded by the
  repeated-timeout rule (`timeoutCheck`, `trust.cc:1401-1466`).  The
  `TrustMark` taken on the stack today (`pthread.cc:313`, `epoll.cc:104`)
  becomes per-thread, mode-independent data (effective-write and read
  counters kept by `ModelExecution` in both modes; fuzzing already counts
  `thrd_writes/thrd_reads`, `execution.cc:1293-1307`).

### 2.8 Migration oracle

Keep today's word encodings behind `--prim=word` until the last step.
For each migrated primitive, `-g --prim=word` and `-g --prim=event` must
give the same verdicts, and for mutex, barrier and rwlock the same
complete/blocked/pruned counts, on the regress suite and the GenMC corpus.

## 3. Per primitive

Headings: **Ev** events, **Ex** exploration, **Tb** tables, **Fz**
fuzzing cost, **-g** behaviour change, **Rk** risks.  GenMC's corpus uses
mutexes (56 files), barriers (11), rwlocks (2) and joins; it has no
condvar, semaphore, trylock, spinlock, once or futex syscall (its
"futex" tests are user-level models).  Count parity therefore binds only
mutex lock/unlock, barrier, rwlock and join.

### 3.1 Mutex: normal, recursive, error-checking, trylock

* **Ev.**  `ATOMIC_LOCK` = RMW(m): reads a release (or the init) and
  writes "held".  `ATOMIC_UNLOCK` = W(m).  `ATOMIC_TRYLOCK` = read, plus
  the write if it read a release.  hb: a lock joins the clock of the
  release it reads (`synchronize`, `execution.cc:865-869`), which is the
  acquire/release pair of today's word (`mutex.cc:16-17`).  A recursive
  relock or unlock below the top level is no action in either mode
  (`mutex.cc:87-90`, `126-129`).  Error-checking and the kind taken from
  a static initializer read `state` only (`pthread.cc:145-175`).  The
  init of an object with no chain is a lazily materialized init event, as
  for memory (`onNAWrite`, `trust.cc:805`).  `pthread_mutex_init` on an
  object that has a chain is a release-like write in both modes (rare;
  today `mutex.cc:66-68` does this only in `-g`).
* **Ex.**  §2.3 and §2.4.  Lock orders come from stale-release reads and
  the ghost's revisit.  A mutex cycle ends with every thread's probe
  reading the chain end: a deadlock.
* **Tb.**  `locked`, `lock_count` by replay (§2.5).
* **Fz.**  One pointer store (`last_lock`).
* **-g.**  None intended: same events and candidates as the lock word.
  The word inside `pthread_mutex_t` (`set_word_location`, `pthread.cc:160`)
  is no longer written.  A failed trylock gets no hb (fuzzing's rule,
  `execution.cc:849-854`); today's acquire read of the holder's CAS write
  may synchronize through a release sequence.  No corpus test uses
  trylock.
* **Rk.**  The claim "chain suffix = today's candidate set" rests on the
  word's writes being totally ordered; unlock by a non-owner and re-init
  under contention break that (both undefined behaviour).

### 3.2 Timed lock, spinlock

* **Timed lock** (`pthread.cc:293-325`): one loop in both modes:
  `try_lock`; on failure `pickBool(TIMEOUT)`; "not yet" pauses
  (`model_retry_pause`, `sleeps.cc:71-85`, a `THREAD_SLEEP`).  TruSt
  answers "timeout" until the repeated-timeout rule says block, and then
  the thread waits as an untimed locker (probe).  **-g**: as today
  (`trust_timeout` after a failed CAS).  **Rk**: the per-thread mark must
  reproduce `-T` counting exactly; regress has lines for it.
* **Spinlock** (`pthread.cc:252-283`): the same model mutex; nothing
  specific.

### 3.3 Condition variable

Today `-g` uses a 64-bit group word (`conditionvariable.cc:89-218`);
fuzzing uses a waiter list.  New, one chain per condition variable whose
state is the set of waiting threads:

* **Ev.**
  * `ATOMIC_WAIT`/`TIMEDWAIT` (`execution.cc:873-935`) = **join**
    RMW(cv), then W(m) (the release).  The thread parks.
  * `NOTIFY_ONE` (`execution.cc:961-976`) = read(cv); if the state read
    has waiters, a write with a pick.  `NOTIFY_ALL` = read, and a write
    if there are waiters.  A notify that reads "no waiter" is lost.
  * **resolve** (TruSt-only action, executed when the driver schedules a
    waiter; fuzzing resumes the thread with no action,
    `model.cc:799-805`): a read of the chain.  Picked: it reads *its
    picker* (the only candidate), and returns.  Still waiting and timed
    (or spurious wakeups on): **leave**, an RMW that removes the waiter,
    then `ETIMEDOUT` or a spurious return (`remove_condvar_waiter`,
    `execution.cc:369-386`).  Still waiting and untimed: a probe (§2.4).
  * Then `lock.lock()` (`conditionvariable.cc:152-154`), an ordinary
    mutex lock that may park.
  * hb: none through the condition variable (fuzzing's notify does not
    synchronize); the mutex carries it.
* **Ex.**  Join versus notify order: the notify's read of the chain
  (stale = "before the join"), or the join's write revisiting a lost
  notify.  Timeout versus notify: both are RMWs reading the same chain
  write, so one becomes the ghost and revisits the other.  Victim: picks
  (§2.7).  A lost wakeup ends with the waiter's probe reading the chain
  end: a deadlock.
* **Wait morphing.**  The code has none: a notified waiter becomes
  runnable and then blocks on the mutex.  In the graph that is a resolve
  followed by a lock probe.  Morphing would only skip a scheduling step;
  it changes no outcome and is not modelled.
* **Spurious wakeups.**  Fuzzing: `waitShouldFail` (`fuzzer.cc:45-56`),
  now a seeded `pickBool(SPURIOUS)`.  `-g`: off by default, as today
  (`execution.cc:890-892`); a flag turns every untimed wait into a timed
  one with no deadline, bounded by the repeated-timeout rule.
* **Tb.**  Waiter list, `wakeup_state`, sleep set: by replay.
* **Fz.**  One list append per wait/notify (the chain); the picked thread
  id stored in the notify action.
* **-g.**  Counts change (no parity constraint; regress has verdict lines
  only).  Verdicts should not, with one exception: today's word gives a
  notify-to-waiter hb edge (acquire/release CASes, `conditionvariable.cc:
  65-73`), which the chain does not.  A program that relies on it gets a
  race report in `-g` as it already does in fuzzing.
* **Rk.**  This protocol is new and unvalidated.  (i) The pick mechanism's
  optimality is argued by analogy with `TW_WEAKFAIL`; test with the graph
  hash (`trust.cc:245-290`) for duplicates.  (ii) "A picked resolve reads
  only its picker" is a restriction of the consistency predicate; if it
  is wrong, executions are lost, not invented.  (iii) Unclear from the
  code: whether the `ATOMIC_TIMEDWAIT` branch for `-g` in `process_mutex`
  (`execution.cc:899-903`) is still reachable, given `trust_timed_wait`.
  Validate by outcome sets against `--prim=word` on a condvar litmus set.

### 3.4 Barrier, once, `__cxa_guard`, rwlock

* **Ev.**  Unchanged model atomics on the object's own words
  (`pthread.cc:386-404`, `924-1026`, `409-760`).
* **Ex.**  As today: a blocked load, revisited.  The wait is `AWAIT`.
* **Tb.**  None (the words are the state).  rwlock slot hand-down
  (`rwlock_child/joined`, `execution.cc:1035,1066`) is mode-free.
* **Fz.**  Faster: `AWAIT` is one action where `prim_wait` is a futex
  call through the model mutex and condvar (`pthread.cc:350-362`); rwlock
  stores stop being exchanges; the guard's `sched_yield` spin
  (`pthread.cc:960` per audit) ends.
* **-g.**  None: `-g` runs the code it runs today.
* **Rk.**  Fuzzing's rwlock relied on "every write is an RMW, so an RMW
  reads the latest" (genmc-mode.md §4.5).  The latest policy must give the
  same guarantee with unordered plain stores; the fuzzing regress lines
  for rwlock, barrier and once are the test.

### 3.5 Futex

* **Ev.**  The fuzzing implementation, kept: `waitq{m, c, waiters,
  signals}` per address (`sysfutex.cc:53-110`, `329-372`).  A wait is
  lock(q.m), value check, cond wait, unlock; a wake is lock, pick up to n,
  signal, unlock.  Three changes: (a) `wq_get` allocates in the snapshot
  heap (it is in the model heap today, `sysfutex.cc:75-77`, so a window
  child would not get it restored); (b) the value check
  (`__atomic_load_n`, `sysfutex.cc:344`) becomes a model load with the
  latest policy, since a native read is not an event and its value would
  depend on the replay order; (c) the seq_cst fence that `-g` puts first
  in wait and wake (`sysfutex.cc:284`, `257`) is emitted in both modes.
* **Ex.**  As a mutex + condvar program.  A lost wakeup is a waiter whose
  probe reads the end of q.c's chain.  Timeouts are the condvar's leave.
* **Tb.**  `waiters`/`signals` are plain data under q.m; replay recomputes
  them.
* **Fz.**  Two more actions per wait (fence, load), one per wake.
* **-g.**  Improves: `FUTEX_WAKE(n)` wakes exactly up to n and returns
  the count (today it wakes every registered waiter and returns 0,
  `sysfutex.cc:219-221`), so a bug that needs "one waiter woken, one left"
  becomes visible.  Costs: about twice the events per call, and the
  orders of the q.m critical sections are explored.
* **Rk.**  Exploration size on libstdc++ `atomic::wait` and
  `counting_semaphore` tests.  If `-g` time grows more than 3x, give the
  queue native join/pick/leave actions (the condvar chain without the
  mutex).

### 3.6 Semaphore

* **Ev.**  Kept: the count is plain data under q.m (`sysfutex.cc:515-530`,
  `571-576`).
* **Ex.**  Orders of critical sections on q.m.  Store buffering through
  two semaphores stays forbidden: every operation is an RMW on q.m's
  chain, so the forbidden outcome needs a cycle in porf.
* **Tb.**  The count is memory, recomputed by replay.
* **Fz.**  None.
* **-g.**  Counts change (no parity constraint).  A `sem_trywait` or
  timed-wait retry loop needs the repeated-timeout decision at the
  failure return, as `trust_sem_wait` has today (`sysfutex.cc:485-494`).
  The thread it blocks is revisited through q.m's chain: a post's lock
  write revisits the loop's lock read.
* **Rk.**  `sem_init` racing with use is a plain store race (reported).

### 3.7 Thread create, join, exit

* **Ev.**  Unchanged and mode-free: `THREAD_CREATE`, `THREAD_JOIN`
  (enabled when the target completed, `execution.cc:1227-1234`), finish.
  The driver already gives a join its porf edge (`trust.cc:720-729`) and
  keeps canonical ids (`onThreadCreate`, `execution.cc:1037,1057`).
* **Tryjoin, timed join**: tier 2.  The done word `tj_done`
  (`sysfutex.cc:772-781`) is written in **both** modes, indexed by a
  per-thread canonical id `Thread::cid` that is assigned at creation
  (TruSt: the ctid; fuzzing: the next unused).  Adoption sets ctid := cid.
  Fuzzing's tryjoin becomes one latest load in place of its `sched_yield`
  (`sysfutex.cc:848-851`); the timed join is load + `pickBool(TIMEOUT)`.
* **Fz.**  One store per thread exit.
* **-g.**  None.
* **Rk.**  `cid` must never collide after a window created threads with
  ctid != runtime id; one allocator for both modes.
* Policy differences stay in the controller: freeing finished helpers
  (`model.cc:513-520`), "main returns" (`execution.cc:437` vs `1242-1250`),
  create-runs-the-child and writes-first (`execution.cc:2253-2265`,
  `model.cc:531-547`).

### 3.8 Sleeps, yields, timed waits in general

`THREAD_SLEEP` is one action with an absolute deadline in both modes.
Fuzzing wakes it on the virtual clock (`schedule.cc:224-245`); TruSt
treats it as a wait that always times out and wakes it only when nothing
else runs (`trust.cc:478-496`), with the repeated-timeout rule
(`trust_sleep_point`, `sleeps.cc:159-208`, `pthread.cc:82`).  With the
mark per thread (§2.7), no mode-specific state is on a stack.  **-g**: none.
`TIMEOUT_WAIT` is already enabled in fuzzing (`execution.cc:1239-1240`).

### 3.9 Pipes, eventfd, poll, epoll

| item | plan | -g change |
|---|---|---|
| channel word, `read`/`write` as RMWs around the system call | unchanged (tier 2) | none |
| readability probe `chan_load` (`pipe.cc:700-707`) | plain load; latest policy in fuzzing | none |
| blocking read, full-pipe write (`pipe.cc:721-743`) | `AWAIT` on the word; `chan_gen` and `chan_changed` (`pipe.cc:380-386`) go | none |
| poll/select/epoll on modelled ends (`epoll.cc:93-132`, `180-204`) | loads + `pickBool(TIMEOUT)`; `fdm_wait` -> `AWAIT` | none |
| kernel disagrees with the word (`pipe.cc:737-739`) | policy: TruSt prunes, fuzzing escapes the channel | none |
| kernel buffers, epoll instances, file offsets, output file | not model state; per-fork fixes v2 §6 F5-F7 | - |
| escaped channel with a live peer; sockets | not replayable and not forkable: windows refused | - |

**Fz**: fewer actions.  **Rk**: an escape inside a window execution
changes `escaped` (snapshot memory, rebuilt by replay) but also the
kernel object, which only F5 restores.

## 4. Seeded PRNG and virtual clock

Today: `random()` from libc, shared with the program (`fuzzer.cc:9-49`),
seeded from the clock (`model.cc:824-834`); each execution's clock bases
are the real clocks (`execution.cc:50-55`).

* **PRNG.**  A private generator (xoshiro256**) owned by the controller.
  Seed of execution i = mix(session seed, i), set after the snapshot from
  model-heap counters, so any single execution reruns alone
  (`--seed S --exec i`).  A fuzz continuation after window w, end state
  k, uses mix(S, w, k).  The program's own `random()` is no longer
  disturbed.
* **Clock.**  The bases become a session epoch (printed; `--epoch` pins
  it).  `vt_now` already advances by rule (`execution.cc:309-314`, `344`;
  `schedule.cc:241`).
* **Trace hash.**  A rolling hash of (thread, action type, value,
  location class) every N actions goes into the session log; a replay
  that differs stops with "diverged at action n".
* **Still nondeterministic**: address-space layout (pointer-keyed program
  logic; any model table keyed by address; no `personality` call exists,
  so the session should re-exec with `ADDR_NO_RANDOMIZE`); kernel I/O
  (files that change, sockets, `/dev/urandom`, pids); escaped channels and
  the program's native fork children (`pipe.cc:512-549`); kernel blocking
  when a thread waits alone on an escaped channel; real timers
  (`snapshot.cc:180-208`); time read without libc (vDSO, `rdtsc`);
  uninitialized memory.
* **Can replay restore a window start?**  Yes for a *closed* run (none of
  the above), at the cost of the prefix per restore.  Measured fuzzing
  speed is about 2-3M actions/s (§0), so a 10^6-action prefix costs about
  0.4 s; a window of 10^4 executions would cost over an hour by replay
  and about ten seconds by fork.

**Recommendation.**  Use both, with different jobs.
1. *Seed replay defines a checkpoint*: (seed, script, action count, trace
   hash).  It survives the process, is what scripts and regression suites
   store, and reaches the window start once per session.
2. *A nested fork caches it*: the window parent W is that state in
   memory; every window execution, `restore` and `continue` forks from W
   (v2 §6).  Window executions never replay the prefix.
3. *Replay is the oracle* for the fork implementation, and the first
   implementation of windows (§7 step 3): with a deterministic prefix,
   each window execution can re-fuzz the prefix from the initial snapshot.
4. A run that is not closed can still be forked (subject to v2 F5-F7) but
   its script is not a regression test; the divergence check says so.

## 5. The switch

### 5.1 fuzz -> window

A switch is taken by the scheduler (`handleChosenThread`, `model.cc:786`)
when `chosen_thread == NULL`, i.e. not between RMW parts (at most one
step of delay, `model.cc:792-806`).

1. **Mode flag** `exec_mode`; `trust` stays the driver pointer (v2 §1).
2. **Root frame from the prefix** (`adoptPrefix`, v2 §5.1): walk
   `action_trace` in sequence order through `beginAction`/`endAction` in
   an adopt mode: `revisitable = 0`, no `ReadAlt`, no `calcRevisits`, rf
   = the stamp of `reads_from`; chain actions get the kinds of §2.1 with
   rf = chain predecessor.  ctid := `Thread::cid`; `allocCtid` starts
   above the largest (`trust.cc:2002` starts at 2).  A prefix event is
   never deleted: `maximalExtension` fails on it (`trust.cc:1861-1865`),
   and `calcRevisits` stops there.  Prefix writes stay rf candidates
   (`obj_wr_thrd_map`; chain writes through §2.3).
3. **Parked threads.**  A thread with a disabled pending lock, or a
   waiter in a condition variable, needs nothing: its first window event
   is its probe or resolve.  A thread parked in `AWAIT` has its blocking
   read in the non-revisitable prefix, so no window write could revisit
   it: enable every `AWAIT` once at the window start.  The thread
   re-reads inside the window and blocks again with a revisitable read.
4. **Clocks** (v2 §3.3): the driver's base is set so that every prefix
   thread's graph clock equals `vclock()`.  Deadlines are absolute.
5. **Liveness counters**: the unified per-thread counters carry over;
   `-b` counts window events only.  **Spin records**: one format in the
   program's frame for both modes (`cmodelint.cc:437-462`; v2 §2.1), and
   spin-assume blocks through `AWAIT`.
6. **SC.**  The prefix's SC order is frozen (§5.3).
7. **Snapshot**: the window parent forks here (v2 §6 F1-F4), or the
   replay variant re-fuzzes the prefix (§4).
8. Refused: `-m` collection was used (`main.cc:285`; step 14 lifts this);
   an escaped channel has a live peer; the prefix is not SC-certified.

Stop conditions and completion are v2 §5.2 unchanged.  A window execution
is an *end state* if every thread is finished, stopped, or parked with a
probe that reads the chain end (or an `AWAIT` whose reads are latest).

### 5.2 window -> fuzz

`continue(k)`: W forks a child that replays end-state graph k (ordinary
TruSt replay), and at `replayLeft == 0` flips `exec_mode` without ending
the execution (v2 §5.3).  Then:

* tables: already those of the end state (I2);
* parked threads: graph-blocked flags are cleared; a disabled pending
  lock, a waiter and an `AWAIT` are fuzzing's own parked states.  Probe,
  resolve and ghost actions left in `action_trace` are inert (the chain
  walks skip probes by type; a ghost never survives, its execution was
  pruned);
* `vt_now` := the largest thread clock; stops are lifted;
* the PRNG is reseeded with mix(S, w, k).

Nothing is converted, restarted or sealed.

### 5.3 SC across switches

* Fuzzing gets v2 §4 (S = execution order; reject an rf whose new mo or
  fr edge would put a psc edge backwards).  A fuzz prefix is then
  RC11-consistent by construction.  Until that lands, run `SCCheck` once
  on the adopted prefix and refuse the window if it fails (audit §1.4).
* A window treats every prefix SC event as S-before every window SC
  event, and filters candidates with the same backward-edge test.  This
  loses window executions whose S would put a window event before a
  prefix event; it keeps `scFeasible` (`trust.cc:1589-1627`) from
  rebuilding the prefix on every read.
* After `continue(k)` the replay order of the window is not necessarily a
  linearization of psc.  First version: check it; if it is not, mark the
  continuation uncertified (it can fuzz on, but the next window is
  refused).  Later: give each window SC event a rank from `SCCheck`'s
  order and let fuzzing compare ranks.  Unclear: how often this occurs.

### 5.4 Prefix size

Adoption is linear in the prefix, and fuzzing without `-m` keeps about
260-470 B per action (§0): 10^7 actions do not fit in 8 GB.  Later step:
adopt lazily.  A prefix write becomes a graph node only when a window
access touches its location (as `TK_NAWRITE` is materialized on demand,
`trust.cc:805-865`); everything else in the prefix is "before the
window".  Then `-m` can stay on, provided `collectActions`
(`execution.cc:2379-2402`) never frees a write that is still an rf
candidate.  That property is not checked here.

## 6. Comparison with v2

| | v2 (two encodings, convert) | v3 (one representation) |
|---|---|---|
| correctness risk | conversion in both directions for 10 primitives, each phase of each primitive restartable; a missed phase is a silent wrong state | no conversion; risk moves to three new driver features (chain candidates, probe/ghost, picks) and one new protocol (condvar).  Mutex, barrier, rwlock are isomorphic to today's `-g` |
| GenMC parity | untouched (`-g` code unchanged) | by construction for tier 2; by isomorphism for mutex; must be re-established by the `--prim` oracle |
| implementation effort | `PrimOp`, `MODEL_RESTART`, `conversionWrite`, `sync_from`, sealing, per-primitive converters | `AWAIT`, latest policy, chain candidates, probe/ghost, picks, per-thread timeout marks; then *delete* the word encodings of mutex, condvar, futex, semaphore |
| fuzzing speed | unchanged | unchanged for mutex/condvar; faster for rwlock, barrier, once, guard, pipes; slightly slower futex calls |
| switch | convert objects, restart parked threads, seal words | adopt prefix, one clock base, `AWAIT` re-read |
| `-g` exploration cost | today's | condvar, futex, semaphore graphs are larger (more events per call) |

Survives from v2: the mode flag, fork snapshots and F1-F7, the TSD and
join findings, `adoptPrefix`, stop conditions, the Controller interface
and protocol (v2 §7), clocks, unified spin records, RC11 SC in fuzzing.
Dropped: restartable primitives, conversion writes, `sync_from`, sealing.

## 7. Order of work

Every step ends with `test/regress/run.sh` and `test/trust/compare.py`
unchanged unless stated, and fuzzing throughput on a fixed set (the two
loops of §0 plus three benchmarks) within 3%.

1. **Seeded PRNG, clock epoch, trace hash** (§4).  *Accept*: the same
   seed twice gives the same trace hash on every closed regress test;
   execution i reruns alone; `-x` lines of regress still pass.
2. **Mode flag and Controller** (Random, Trust; v2 §7).  The heuristics
   and all `Fuzzer` calls move behind it.  *Accept*: regress, GenMC
   counts and step-1 hashes identical.
3. **Atomics-only window by seed replay.**  `adoptPrefix`, ctid = cid,
   clocks, stop conditions (N events, finish, `file:line`), unified spin
   records, `AWAIT` for spin-assume, `SCCheck` on the prefix.  A window is
   refused if the prefix touched a primitive or an fd.  Each window
   execution re-fuzzes the prefix from the initial snapshot.  *Accept*:
   (i) a window at N=0 gives plain `-g` counts on the atomics part of the
   corpus; (ii) oracle: complete window executions = full `-g` executions
   whose first N events (thread, index, rf) equal the prefix; (iii) a
   stale prefix write is read in some window execution.
4. **window -> fuzz and the script interface.**  Record end-state graphs;
   `continue(k)`; line protocol and Python client with `fuzz`,
   `run_until`, `state`, `window`, `explore`, `outcomes`, `continue`.
   *Accept*: a scripted fuzz -> window -> fuzz -> window session on a
   lock-free queue gives the same output twice; a bug that needs one
   window outcome and a later interleaving is found; a script stored as
   (seed, commands) passes as a regression test.
   **Milestone: usable on atomics-only programs.**
5. **RC11 SC in fuzzing** (v2 §4) and the S-cut (§5.3).  *Accept*: regress
   (the SC files v2 §4.3 lists); the validator finds no violation; no-SC
   throughput unchanged; windows open on seq_cst programs without the
   prefix `SCCheck`.
6. **Nested fork snapshots** (v2 F1-F4).  *Accept*: steps 3-4 give the
   same window results by fork and by replay; a thread created before the
   fork finishes in a child (including `pthread_exit` and `thread_local`
   destructors); no hang.
7. **`AWAIT` and tier 2**: barrier, once, guard, rwlock, `tj_done` in both
   modes, latest policy; delete `prim_wait`/`prim_wake` and fuzzing's RMW
   variants.  *Accept*: regress (deadlock lines for barrier, rwlock, once
   in both modes); corpus barrier and rwlock counts identical; windows
   with a thread parked in each.
8. **Chain framework and mutex** behind `--prim=event`: `last_lock`,
   `prim_candidates`, probe, ghost.  *Accept*: `-g --prim=event` equals
   `--prim=word` on complete, blocked and pruned counts over regress and
   the corpus; a window opened while T1 holds and T2 is parked finds the
   `-g` outcomes; after `continue`, T2 takes the lock after T1's unlock;
   no false race on the protected data across both switches.
9. **Timeout decision and per-thread marks**: timed lock, sleeps, yields,
   timed join.  *Accept*: regress `-T` lines; a timed wait that spans a
   switch sees a monotone clock.
10. **Condition variable** (§3.3) with picks.  *Accept*: regress condvar
    lines in both modes; outcome sets equal `--prim=word` on a litmus set
    (lost wakeup, two waiters with one notify, timeout against notify,
    notify_all); no duplicate graph; windows with a parked waiter, with a
    picked-not-resumed waiter, and with a timed wait across the switch.
11. **Futex and semaphore** on `waitq` (§3.5, §3.6).  *Accept*: regress
    (`sem-sb`, libstdc++ `atomic::wait`, `counting_semaphore`, the futex
    deadlock lines); `-g` time on them at most 3x today's; a new test
    where `FUTEX_WAKE(1)` with two waiters deadlocks is found by `-g`.
12. **fd model**: `AWAIT` for channels, plain `chan_load`; then v2 F5-F7.
    *Accept*: regress pipe/eventfd lines; a window with buffered pipe
    data gives every child the same bytes; a window with a live peer is
    refused.
13. **Remove `--prim=word`** and the word encodings (`state.word`, the
    group word, `futex_seq`, `trust_sem_wait`).  *Accept*: regress and
    compare unchanged from step 12.
14. **Scale**: lazy prefix (§5.4), `-m` in hybrid sessions, the park rule
    (§2.4), interactive tools (`candidates` with reasons, `explain`).
    *Accept*: a 10^7-action prefix opens a window under the 8 GB limit;
    park rule: complete counts unchanged, blocked counts lower.

## 8. Open questions and risks

Largest first.

1. **The condvar protocol and picks are new TruSt machinery** (§3.3,
   §2.7).  Nothing in the corpus checks them.  Mitigation: the `--prim`
   outcome oracle and the duplicate-graph check.
2. **Mutex parity is argued, not measured.**  The isomorphism in §2.3 and
   §2.4 depends on the chain suffix rule matching `r_modification_order`
   on the lock word.  Step 8's count comparison decides it.
3. **`-g` cost of futex and semaphore** as mutex + condvar code (§3.5).
   Fallback: native queue actions.
4. **Latest policy in fuzzing** must reproduce what the RMW variants
   guaranteed for rwlock and channel words (§3.4).
5. **Determinism is only for closed runs** (§4).  Address-space layout is
   the likely surprise; whether any model table's iteration order depends
   on addresses was not checked.
6. **SC across the cut** restricts windows (§5.3), and the order of a
   replayed window may not be a psc linearization.  Whether fuzzing
   prefixes are RC11-consistent today is still unknown (audit §6).
7. **Fork snapshots**: glibc state of pre-fork threads beyond TSD, and
   shared kernel objects (v2 §9).
8. Unchanged from the audit: `-g` has no mixed-width handling;
   genmc-mode.md §3.3 describes per-thread malloc arenas that the code
   does not have; whether `applyBackRev` keeps a window-materialized
   `TK_NAWRITE` of a prefix plain store (`trust.cc:2059-2064`).
9. `collectActions` and rf candidates (§5.4): not read closely enough to
   say that collection keeps every write a window could read.
