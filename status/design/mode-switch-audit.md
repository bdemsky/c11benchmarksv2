# Mode-switch audit: randomized execution <-> TruSt windows inside one execution

Status: design audit, read-only (2026-12-10).  Code: `wt-next` (branch
`next`, HEAD 6c88472).  Inputs: `doc/mcp-interface.md`, `doc/genmc-mode.md`
§3, §4.5, §9.  All `file:line` references are to `wt-next`.

Goal: randomized execution (or follow a script) to a state; open a *window* and explore it
exhaustively with TruSt, each window execution restarting from a snapshot
taken at the window start; then continue randomized execution from one window end state;
repeat.  Driven over a line protocol by a Python client.

## 0. Summary

1. **The mode is one global pointer, `TrustDriver *trust`** (`trust.cc:30`,
   `trust.h:427`).  It means both "the driver exists" and "use -g
   encodings".  The program's `fork()` wrapper already flips it
   (`pipe.cc:537`, `trust = NULL`) to move a forked child onto randomized execution
   encodings.  That precedent works only because the child has one thread and
   leaves the model.  It converts no state (see §1.10).
2. **The real obstacle is code in mid-flight, more than representation.**
   At any scheduling point every suspended thread sits inside C++ code
   that already branched on `trust`.  It holds mode-specific locals: a
   `TrustMark` (`pthread.cc:313`, `pthread.cc:781`, `epoll.cc:104`),
   spin-loop records in the program's own frame (`cmodelint.cc:437-462`),
   and a randomized execution `wq_wait` in a pthread condvar (`sysfutex.cc:92-110`).
   Flipping `trust` there is unsound.  So: **unify every primitive on the
   -g word encoding** (they already keep their state in the program's own
   object), and give both modes one *resumable* blocking action.  A switch
   is then allowed only at a "quiescent" scheduling point (§2.3).
3. **One new runtime action is needed: `AWAIT`.**  It replaces
   `cds_assume(0)` used for blocking, `prim_wait`, `fdm_wait`, `wq_wait`
   and the randomized execution `ATOMIC_WAIT`.  In -g it is never enabled (revisits do
   the work, as `ASSUME_FAIL` does today).  In randomized execution it becomes enabled
   once a location read in the thread's block region has an mo-later write.
   The thread then returns into its retry loop.  With it, -g encodings run
   unchanged under randomized execution, and a thread blocked at a switch is valid in
   both modes.
4. **Snapshots.**  Today every execution is a `fork()` child of one
   snapshot taken at model start (`snapshot.cc:171-237`, `model.cc:820`).
   A fork at the window start is feasible: the rollback-ID protocol already
   allows nesting (`snapshot.cc:210-225`), and user threads are ucontexts on
   one OS thread.  But it needs specific fixes:
   * helper pthreads do not exist in the child.  `Thread::freeResources`
     joins them and **hangs**.  Verified with a standalone test on glibc
     2.43: joining a pre-fork thread in a fork child blocks forever.
   * kernel objects (pipe buffers, eventfd counters, epoll instances, the
     program-output tmpfile) are *shared* by all window children.
   * model-heap (non-snapshotted) state that is per-execution must be saved
     and restored at the window start.

   **Replay of the prefix** (decisions recorded) is the safe first
   implementation and an oracle for the snapshot version.
5. **The controller hook already half-exists.**  `RandomScheduler` has virtual
   `selectThread`/`selectWrite` (`randomsched.h`), and TruSt skips it in two
   places (`model.cc:271`, `execution.cc:738`).  A `Controller` interface
   with roughly five methods covers random, TruSt and interactive control
   (§5).  Prefix adoption (randomized execution to window) is a new `TrustDriver` entry
   point that builds the root frame from `action_trace` with every event
   non-revisitable.  The `revisitable` flag and its check already exist
   (`trust.cc:1861`, `trust.cc:2070`).

Hard blockers (switch impossible or unsound unless fixed): -m action
collection (§1.4); threads inside mode-specific primitive code (§2.3);
kernel-shared fd state and escaped channels with a live peer process under
the snapshot approach (§1.6, §4); fork-snapshot thread joins (§4); SC model
mismatch (§1.4, *unclear*); mixed-width atomics in -g (§1.4, *unclear*).

## 1. Inventory

Legend for the recommendation: **(a)** unify (named encoding); **(b)** two
encodings plus conversion at the switch; **(c)** already mode-independent
(at most a policy difference with no state to convert).  **BLOCKER** marks
an item that makes a switch impossible or unsound as the code stands.
"-g serves randomized execution?" asks whether the -g encoding could be used by randomized execution
unchanged.

### 1.1 Blocking: the common substrate

| site | randomized execution | -g | -g serves randomized execution? | rec. |
|---|---|---|---|---|
| `cds_assume` `cmodelint.cc:371-383` | sets `asserted`: the execution is abandoned | `ASSUME_FAIL` pending forever, `ASSERT(0)` if resumed | no: randomized execution has no revisits; a blocked thread must resume | **(a)** new `AWAIT` for blocking sites; keep `cds_assume` for user `assume` only (identified today by position string, `execution.cc:2873`) |
| `prim_wait`/`prim_wake` `pthread.cc:350-362` | `SYS_futex` wait on the word with the seen value (EAGAIN if memory already differs) | `cds_assume(0)` | n/a | **(a)** `AWAIT` |
| block regions `cds_block_region` `cmodelint.cc:395`, `execution.cc:2699-2723` | no-op | records `Thread::block_start/kind` | yes | **(c)**: record in both modes, since `AWAIT` needs the region |

`AWAIT` semantics: the pending action is enabled iff some location the
thread accessed since `block_start` has a write that is mo-after the one it
read.  `region_reads_latest` (`execution.cc:2761-2805`) already computes the
negation.  Randomized execution re-evaluates enabledness at every scheduling step, as for
`ZNE_WAIT` (`model.cc:522-526`).  All threads in `AWAIT`, with none enabled,
is a deadlock (`is_deadlocked`, `execution.cc:494`).  Every -g block site
must therefore sit in a loop that re-reads.  Most already do (cond wait,
sem, barrier, once, rwlock, pipe read).  `mutex::lock` (`mutex.cc:92-94`)
and futex wait (`sysfutex.cc:298-304`) need a loop or a "spurious wakeup"
return.

### 1.2 Primitive encodings

| primitive | randomized execution | -g | -g serves randomized execution? | rec. |
|---|---|---|---|---|
| mutex (normal) `mutex.cc:84-97`, `pthread.cc:160` | `ATOMIC_LOCK` model action on `snapmutex` state (`state.locked`); unlock wakes waiters (`execution.cc:839-950`) | acquire CAS 0->1 on the word **inside the `pthread_mutex_t`** (`set_word_location` only if trust, `pthread.cc:160`); fail => assume | yes, with `AWAIT` | **(a)** -g word; also sets `state.locked` (already done in -g, `mutex.cc:95`) |
| recursive | `lock_count` on `state` in both modes (`mutex.cc:85-88`) | same | yes | **(c)** (state in snapshot heap, mode-free) |
| error-checking | `mutex_relock_error` on `state.locked` (`pthread.cc:175`) | same | yes | **(c)** |
| kind from static initializer | `__kind` bits `pthread.cc:145-157` | same | yes | **(c)** |
| spinlock `pthread.cc:252-283` | snapmutex, model lock action | word = the `pthread_spinlock_t` (`pthread.cc:259`) | yes | **(a)** as mutex |
| timed lock `pthread.cc:293-325` | `try_lock` loop + `model_retry_pause` on vclock | timeout decided by `trust_timeout`, `timePasses` | encoding yes, *timeout policy* no | **(a)** encoding; timeout = controller policy (§5) |
| rwlock `pthread.cc:409-760` | same 12-word encoding, but stores are exchanges and loads are `fetch_add(0)` (`pthread.cc:510-523`) so that randomized execution reads the latest; waits via `prim_wait` | plain stores/loads, assume | yes once `AWAIT` handles stale reads (it re-runs only when a newer write exists) | **(a)** -g variants; init stores `pthread.cc:664` become unconditional |
| condvar `conditionvariable.cc:80-219`, `pthread.cc:739` | `ATOMIC_WAIT`/`NOTIFY_*` actions; waiter list `condvar_waiters_map`; random spurious wakeup `random scheduler->waitShouldFail` (`execution.cc:892`); timed wait `randomizeWaitTime` (`execution.cc:904`); notify victim `random scheduler->selectNotify` (`execution.cc:966`) | one 64-bit word with glibc-style groups in the program's `pthread_cond_t`, CAS loops, assume | yes with `AWAIT`; spurious wakeups become an `AWAIT` that returns early and leaves the group (the timeout path, `conditionvariable.cc:194-197`) | **(a)** -g word.  **BLOCKER today**: a thread parked in `ATOMIC_WAIT` has no group count in the word, so a later -g notify loses it |
| futex `sysfutex.cc:200-372` | `waitq` per address (`model_calloc`, **model heap**) holding a pthread mutex and cond (which recurse into the model mutex and condvar); counts `waiters/signals` | wake word table `futex_seq` (process memory) + per-canonical-thread `futex_wakes`; wait = 2 loads + assume | yes with `AWAIT`; `futex_wakes` index needs a thread id, for which the runtime id works in randomized execution (§1.7) | **(a)** -g.  **BLOCKER for a snapshot**: `waitq` lives in non-snapshotted memory (`sysfutex.cc:75-77`), so its counters are not restored per window execution |
| semaphore `sysfutex.cc:429-580` | plain `*sem_count` under the `waitq` mutex, not model atomics | seq_cst load+CAS on the count, `fetch_add` post, init store | yes with `AWAIT` | **(a)** -g.  Conversion if not unified: a randomized execution-written count has no write history; the first -g access materializes it (`convertForAccess`, `execution.cc:709`), which is acceptable |
| barrier `pthread.cc:386-404` | same words; `prim_wait` | same; assume | yes | **(a)** (already shared, only `prim_wait` differs) |
| once `pthread.cc:998-1026` | same word; `prim_wait` | same; assume | yes | **(a)** |
| `__cxa_guard_*` `pthread.cc:924-990` | same bytes; `sched_yield` spin (`pthread.cc:960`) | assume | yes | **(a)**: `AWAIT` instead of yield |
| thread join done-words `sysfutex.cc:772-850` | `th->is_complete()` + `model_retry_pause` / `sched_yield` | `tj_done[ctid]` acquire load, written by `trust_thread_done` (`sysfutex.cc:774-781`) only in -g | yes if randomized execution also writes `tj_done` | **(a)**: write it in both modes; use runtime id = canonical id for prefix threads (§3.2).  **BLOCKER if not**: after a randomized execution prefix, `tj_done` of finished threads is 0 and window tryjoins see them running |
| sleeps, yield `sleeps.cc:222-235`, `pthread.cc:78-115`, `libthreads.cc:36` | `THREAD_SLEEP` with vclock deadline; yield runs lone-spin livelock check (`pthread.cc:95-112`) | sleep = timed wait that always times out (`trust_sleep_point`); woken by `selectThread` only when nothing else runs (`trust.cc:478-496`) | encoding (`THREAD_SLEEP` action) is shared; policy differs | **(c)** with policy in the controller; clocks are **(b)** (§1.8) |
| timed waits in general (`TrustMark`, `trust_timeout*`, `cmodelint.cc:510-560`) | deadline on vclock | repeated-timeout rule, `TIMEOUT_WAIT`, resume grants | no (different policy) | **(b)**: two policies over one encoding; `TrustMark` objects on thread stacks make it **mode-specific mid-flight** (§2.3) |
| `ZNE_WAIT`, spin annotations `cmodelint.cc:390-500` | not emitted (`if (trust)`) | wait action, load annotation | n/a: reductions | **(c)**: no state survives; enabled in randomized execution (`execution.cc:1238`) |

### 1.3 fd model (`pipe.cc`, `epoll.cc`)

| item | randomized execution | -g | rec. |
|---|---|---|---|
| channel word `chans[]` (static, process memory, `pipe.cc:140`) | same word | same | **(c)** representation |
| readability probe `chan_load` `pipe.cc:700-707` | RMW adding nothing (reads latest) | acquire load | **(a)** -g load + `AWAIT` |
| blocking read `pipe.cc:721-743`, full-pipe write `pipe.cc:925-945` | wait on `chan_gen` futex (`pipe.cc:709-717`, woken by `chan_changed` `pipe.cc:380-386`) | assume | **(a)** `AWAIT` |
| kernel disagrees with the word `pipe.cc:768-778`, `pipe.cc:1202` | channel escapes the model | execution pruned | **(c)** policy (prune vs escape) |
| poll set rule `epoll.cc:148-161`, `epoll.cc:328-341` | `fdm_local` (every write seen) | `fdm_modelled` (not escaped) | **(c)** policy |
| poll/epoll timeouts `epoll.cc:93-132`, `epoll.cc:246-250`, `388-429` | vclock slices, kernel block when alone | timeout rule, assume | **(b)** policy, as timed waits |
| escaped channels / external peers `pipe.cc:390-445` | kernel decides | kernel decides; replays agree only if the outside world is deterministic | **BLOCKER for windows** when a peer process (the program's own `fork` child, which runs natively) holds the other end: the peer is not snapshotted, so each window execution talks to the same live process |
| kernel buffers of modelled pipes/eventfds, epoll interest lists | n/a | n/a | **BLOCKER for the fork snapshot only** (§4): shared between window children; must be recreated per child or windows refused while any modelled channel is non-empty |

### 1.4 Atomics and memory model

| item | randomized execution | -g | rec. |
|---|---|---|---|
| rf choice `process_read` `execution.cc:722-822` | random candidate `random scheduler->selectWrite`, lazily filtered by `r_modification_order` | all candidates filtered (+`scFeasible`), `trust->chooseRF` | **(c)** state; the choice moves behind the controller (§5) |
| first access to a location w/o history `convertForAccess` `execution.cc:699-712` | `convertLatestContents` (current contents, hb-before everything) | `convertNonAtomicStore` (a TK_NAWRITE by the plain writer) | **(c)** at the switch (both leave a write action in the lists); keep per-mode |
| mixed width `check_access_width` `execution.cc:605-690`, called `execution.cc:1311` | overlapping widths: forget the locations, take the current contents | not handled (locations keyed by address; no width check found in `trust.cc`) | **unclear**: -g on mixed-width programs looks unsound independently of switching; windows inherit it.  Forgotten prefix writes drop out of the rf candidates (incomplete, not unsound) |
| RMW atomicity `execution.cc:2014-2026` vs `execution.cc:1280-1291` | "second RMW" candidates filtered | allowed, then pruned (`noteAtomicityViolation`) | **(c)** policy |
| weak CAS `execution.cc:1330-1347` | random spurious with `-w`, never twice in a row (`Thread::cas_spurious`) | `TW_WEAKFAIL` work item; `-W` bound | **(c)** state (`ModelAction::cas_spurious`); decision in the controller |
| SC `get_last_seq_cst_write/fence` `execution.cc:1862-1883`, read filter `execution.cc:2010` | S = execution order (C11 29.3), `obj_last_sc_map` | `SCCheck` lazy psc (`sccheck.cc`, `trust.cc:1589`) | **(a)** lazy SC in both modes (the plan in genmc-mode.md §4.3, not done).  **unclear/BLOCKER**: (i) whether every randomized execution prefix is psc-consistent was not checked; the window would then prune every execution.  Mitigation: run `SCCheck` on the adopted prefix and refuse if inconsistent.  (ii) After a window, `obj_last_sc_map` (`execution.cc:1580`, updated in both modes) holds the *execution-order* last SC write, which need not match the psc order the window chose |
| `-m` action collection `model.cc:464-478`, `canprune` `execution.cc:808` | frees old actions, prunes read lists | forbidden with -g (`main.cc:285`) | **BLOCKER**: a collected prefix cannot be adopted.  Forbid `-m` in hybrid sessions (`canprune` only drops reads from per-location lists, which is fine: `action_trace` keeps them) |
| heap reuse `free`/`munmap` hooks `sysfutex.cc:864-975`; new thread stack `threads.cc:137-148` | `forget_range` drops model write histories | race shadow reset only; histories kept, lcid binding | **(c)** per-mode policy, no state to convert |
| user heap addresses | glibc malloc | glibc malloc.  genmc-mode.md §3.3 describes per-thread arenas, but no `malloc` interposition exists in the code (`nm -D libmodel.so` exports `free` only, `sysfutex.cc:869`) | **(c)**; doc/code mismatch noted |
| mo graph, clock vectors, hb, release sequences (`cyclegraph.cc`, `clockvector.cc`, `synchronize`) | shared code | shared code | **(c)** |

### 1.5 Race detection (`datarace.cc`, `librace.cc`)

Shadow words and clock vectors are the same in both modes.  -g additionally
turns a race into an execution bug (`trustRaceBug`, `datarace.cc:300-307`,
called at `datarace.cc:479,689,760,829,1036,1107,1320,1404`).  Randomized execution
prints it once per `RaceSet` entry; `raceset` is in the model heap and
dedups across executions (`datarace.cc:18,43`).  `librace.cc:25-59`: -g
feeds plain stores to the timeout-effect tracker (`notePlainStore`).
**(c)**: reporting policy only.  In a window a race between a prefix access
and a window access is found per window execution.

### 1.6 Thread lifecycle

| item | randomized execution | -g | rec. |
|---|---|---|---|
| freeing finished threads `model.cc:513-520` | joins the helper pthread as soon as possible | keeps it until the execution ends (TLS reuse, genmc-mode.md §11) | **(c)** policy.  Inside window children, joining is **impossible** (§4) |
| main returns `execution.cc:437` vs `execution.cc:1242-1250` | ends the execution | waits for other threads (GenMC) | **(c)** policy; window completion is defined by stop conditions anyway |
| CREATE runs the child next `execution.cc:2253-2265`; writes-first heuristic `model.cc:531-547` | yes | no | **(c)**: scheduling policy, moves into the random controller |
| RMW continuation `chosen_thread` (`execution.cc:2251`, `model.cc:792-806`) | both | both | **(c)**, but a switch must not fall between RMW parts (§2.3) |
| canonical ids `rt2c/c2rt` `trust.cc:110-125`, `onThreadCreate` `execution.cc:1037,1057` | none | ctid per thread | **(b)**: at adoption ctid := runtime id for prefix threads (stable, the prefix is fixed); new window threads allocate above the maximum (`allocCtid`, `trust.cc:1989`, must start there, not at 2) |
| rwlock slot hand-down `Thread::rwlock_child/joined` (`execution.cc:1035,1066`) | both | both | **(c)** |
| `pthread_t` values `execution.cc:1046` | `pthread_counter` | same | **(c)** |
| thread done word `tj_done` | not written | written | see §1.2, **(a)** |

### 1.7 Per-thread counters that survive in program frames or `Thread`

* Spin records `cds_spin_enter/exit` (`cmodelint.cc:437-462`): randomized execution
  stores `rec[0]=thread_writes`, `rec[1]=on&&report`; -g stores
  `rec[0]=effWriteCount pair`, `rec[1]=block region`.  They live **in the
  program's stack frame** across iterations.  A thread inside a spin loop
  at the switch would hand -g a bool as a block region
  (`set_block_region(rec[1])`).  **BLOCKER → (a)**: one record format
  (block region + a mode-independent per-thread effective-write counter,
  kept by `ModelExecution` in both modes).
* `cds_spin_begin` / `cds_spin_end` (`cmodelint.cc:419-434`): the same issue
  for the value returned to the frame.  **(a)**.
* Randomized execution counters `thrd_writes/thrd_reads` (`execution.cc:1293-1307`) and
  `Thread::yield_*`, `spin_run` (`pthread.cc:95-112`): only randomized execution
  maintains them.  After window→randomized execution they are stale, which only delays a
  livelock report.  **(c)**.  Better to maintain them in both modes, at the
  cost of one increment per action.
* -g counters `nWrites/nEff/nReads/iterWrote/to/toKeys/toWin`
  (`trust.h:375-410`): start fresh at adoption.  Fresh counters can only make
  the repeated-timeout rule block *later* (`iterWrote` defaults to "wrote",
  `trust.cc:130`).  **(b)** trivial.

### 1.8 Clocks

Randomized execution: one virtual clock per execution, `priv->vt_now` from bases taken
at model start (`execution.cc:40-79`, `execution.cc:304-320`).  It advances
1 us per action (`execution.cc:344`) and jumps to the earliest deadline
when all threads sleep (`schedule.cc:224-245`).  -g: per-thread Lamport
time along porf, `TrustDriver::virtualTime/timePasses/evTime`
(`trust.cc:1187-1244`), based at driver construction (`trust.cc:89-94`).
Dispatch is in `sleeps.cc:51-56` and `sleeps.cc:88-93`.  **(b)**:
randomized execution→window sets the driver base so that every prefix thread's clock
equals `vclock()` at the switch (`vtLast[c]`, and `evTime` of every prefix
event = that value).  window→randomized execution sets `vt_now` to the maximum over threads
of the -g clock, so no thread sees time go backwards.  Pending sleep
deadlines (`wake_time`, `execution.cc:322-334`) are absolute in both
modes, so they survive.

### 1.9 Liveness, livelock, deadlock

| check | randomized execution | -g | rec. |
|---|---|---|---|
| end-of-execution deadlock | `is_deadlocked` (`execution.cc:494`, `model.cc:418`) | `blocked_is_deadlock` with "reads see latest" (`execution.cc:2844`, `model.cc:562-580`) | **(c)** policy; with `AWAIT` randomized execution's check becomes "no `AWAIT` enabled", the same predicate as -g |
| lone-spinner livelock `check_lone_spin` `execution.cc:476-492` | yes | no (spin-assume instead) | **(c)** |
| event bound `-b`, `spinOverBound`, cut-off (`trust.cc:565`, `trust.cc:1085`) | none | per execution | **(b)**: count window events only |
| `TIMEOUT_WAIT` resume `execution.cc:2807`, `trust.cc:1468-1515` | always enabled (`execution.cc:1240`) | grants | **(c)** |
| `-G` park after bug `model.cc:93-111` | n/a | thread parked | **(c)** |

### 1.10 The forked-child precedent

`fork()` (`pipe.cc:512-549`) sets `model_forked_child`, `inside_model`, and
`trust = NULL`.  Every primitive then takes its randomized execution branch, whose model
action `switch_thread` hands to `forked_child_action` (`model.cc:654-729`).
That runs it natively on memory.  Lessons:
* It is sound only because nothing is converted: the child is
  single-threaded and leaves the model.
* It works for mutexes only because -g *also* maintains the randomized execution
  `state.locked` (`mutex.cc:95`, `mutex.cc:110`, `mutex.cc:126`).  For the
  sem_t, futex and once words, both modes keep the value in the same
  program word.  So **shared representation makes a switch free.**  This is
  the argument for (a).
* Waiters (cond groups, futex registrations) are simply dropped.  The
  child refuses to wait forever (`forked_child_stuck`).  A real switch
  cannot drop them.
* Code also tests `model_forked_child` directly (`librace.cc:22-89`,
  `datarace.cc:417...`, `sleeps.cc:46...`, `threads.cc:86,329`,
  `sysfutex.cc:75,408`): a third "mode" that should keep its own flag.

## 2. Execution state at a switch

### 2.1 What each side holds

**ModelExecution** (snapshot heap, `execution.h:156-260`, `execution.cc:40-79`):
`action_trace` (every action in execution order, with seq numbers, rf, clock
vectors `cv`/`rfcv`); per-location lists `obj_map`, `obj_thrd_map`,
`obj_wr_thrd_map` (rf candidates); `mo_graph` (CycleGraph: coherence and
RMW edges); `thrd_last_action`, `thrd_last_fence_release`;
`obj_last_sc_map`; `loc_width`; `condvar_waiters_map`; `mutex_map`/`cond_map`
(`pthread_*_t*` to model object); `thread_map`, `pthread_map`,
`pthread_counter`; `priv`: `next_thread_id`, `used_sequence_numbers`,
bugs, `asserted`, `thrd_writes/reads`, `vt_*`.  Scheduler: enabled and
sleep sets (`schedule.cc`).  Per `Thread`: pending action, state,
`block_start/kind`, `cas_spurious`, yield counters, `rwlock_slot`,
`trust_site`.

**TrustDriver** (model heap, persists, `trust.h:325-470`):
*exploration state*: `stack` of `TFrame{graph: TEvent[], work: TWork[],
nextstamp, nextctid, revStamp}`, the complete-graph hash set
`seenHashes`, `spurSites`, statistics.  *Per-execution state* (reset in
`beginExecution`, `trust.cc:110-178`): `rt2c/c2rt`, `nextIdx`, `thrEv`,
`execAct` (graph index to `ModelAction*`), `porf` (index * stride),
`seqR/seqW`, `createGi`, `parentC/createIdx`, `naActs/naGis`, `locTab`
(address to lcid), `minReader`, `replayLeft`, `curGi`, `scEvents`, the
`SCCheck` scratch, clocks `vtLast/evTime`, and timeout/spin/ZNE/annotation
tables.

### 2.2 randomized execution → window: what must be built

New entry `TrustDriver::adoptPrefix(ModelExecution*, stops)`, called at a
quiescent point (§2.3).  It walks `action_trace` in seq order (seq order
is a linearization of porf, since C11Tester never reads an unexecuted
write):
1. A fresh root `TFrame`.  For each action: `beginAction`/`endAction` in an
   *adopt* mode.  This gives the same `kindOf` (`trust.cc:41`), idx, stamp
   and lcid, plus `computePorf` (`trust.cc:694`), `seqR/seqW`, `minReader`
   and `thrEv`.  A merged RMW action yields two events (RMWR and RMWW, as
   `check_current_action` does, `execution.cc:1280-1310`); a failed CAS
   yields one read; materialized non-atomic stores become `TK_NAWRITE` via
   `onNAWrite`.  The adopt mode sets **`revisitable = 0`**, `curNew=false`
   (no `calcRevisits`, no `ReadAlt`) and `rf` = the stamp of `reads_from`.
2. ctids: prefix runtime id = ctid.  `nextctid` = max+1, and `allocCtid` must
   not hand out ids below it (it starts at 2 today, `trust.cc:2002`).
   `tj_done`/`futex_wakes` are indexed by ctid, which then agrees with
   randomized execution's runtime-id indexing (§1.2).
3. `replayLeft = 0`, `execAct` filled.  Window executions do **not** replay
   the prefix: it is already in memory (snapshot) or forced (replay
   variant, §4).
4. Clocks (§1.8), and fresh spin/timeout tables (§1.7).
5. Checks: run `SCCheck` on the prefix (refuse if inconsistent, §1.4); no
   `-m`; no thread in a mode-specific region.

Fixed prefix and weak behaviours across the cut:
* A prefix event never gets a `ReadAlt` (adopt mode pushes none).  It is
  never deleted by a backward revisit, because `maximalExtension` fails on
  a non-revisitable event (`trust.cc:1861-1865`) with `failMonotone`, so
  `calcRevisits` stops at the first prefix read (`trust.cc:1937-1960`,
  newest first).
* Prefix writes stay rf candidates.  `build_may_read_from` reads
  `obj_wr_thrd_map`, which randomized execution keeps except for forgotten (freed or
  mixed-width) locations (§1.4).  `giOfWrite` must find them, which
  `seqW` does after step 1.
* `TK_NAWRITE` of a prefix plain store materialized *during* the window
  gets a window stamp.  `cutTo` can drop it and the replay re-creates it.
  Its identity `(ctid, k, loc)` is stable.  Needs a test; I could not
  convince myself from the code alone that `applyBackRev`'s `inview` rule
  (`trust.cc:2059-2064`) keeps it when needed.

Window completion: `selectThread` (`trust.cc:412`) must skip threads at
their stop condition.  `finishRunExecution` (`model.cc:562-583`) must count
"all stopped/finished/blocked" as complete.  `blocked_is_deadlock` must
treat a stopped thread as not blocked.  `reset_to_initial_state`
(`model.cc:200-218`) must roll back to the *window* snapshot id, so
`snapshot` becomes a stack.

### 2.3 Quiescent switch points

A switch (in either direction) is allowed at a scheduling point
(`switch_thread`) only if:
* `chosen_thread == NULL` (not between RMW parts, `model.cc:792-806`);
* every thread is outside mode-dependent runtime code, or parked in
  `AWAIT`.  Implement this as a per-`Thread` depth counter raised by each
  primitive entry point (the `TRUST_SITE()` scopes, `trust.h:446`, are
  nearly that set) and lowered on exit.  `AWAIT` records that its caller
  loops.  Until the primitives are unified this is the only sound rule, and
  it can starve: a thread blocked in a randomized execution mutex wait is never
  quiescent;
* no `TrustMark` is live (implied by the above);
* -g→randomized execution: threads in `ASSUME_FAIL` from user `assume` remain blocked
  forever, and randomized execution counts the run as abandoned.  Threads in a
  block-`AWAIT` become randomized execution-`AWAIT` (no change, since it is one action).

### 2.4 window → randomized execution

An end state is a complete window execution.  It exists only in its child
process at the moment it ends.  Proposal:
1. During exploration, record the graph (window events only) of every
   complete execution the client may want, keyed by an id (`printGraph`
   already dumps it, `trust.cc:2167`).  Recording all of them is also what
   `summarize(window)` needs.
2. To continue from end state k: restore the window snapshot, set the top
   frame to graph k, and replay it (the normal TruSt replay,
   `selectThread` replay branch `trust.cc:438-456`).  When `replayLeft`
   reaches 0, set the mode to randomized execution **without ending the execution**.
   Then: `vt_now` := max thread clock; threads stopped by the window become
   schedulable; `ASSUME_FAIL` block sites are already `AWAIT` after
   unification; the driver's per-execution state is dropped.
   `ModelExecution` needs nothing else, since its lists, mo and clocks were
   built by the same code during the window.
3. Caveat: SC (§1.4, `obj_last_sc_map` vs the psc order).
4. Alternative: keep the end-state child alive (pause instead of exit) and
   let the client pick.  That costs one parked process per kept end state
   and does not fit DFS exploration, which must end each child before the
   next starts.

## 3. Snapshots

### 3.1 Today

`createModelIfNotExist` → `snapshot_system_init` → `ModelChecker()` →
`startChecker` (`model.cc:135-148`, `model.cc:820-838`).  `take_snapshot`
swaps to `fork_loop` (`snapshot.cc:171-237`).  It forks one child per
execution and waits; the child `setcontext`s back into `startChecker` and
runs the program.  At the end, `reset_to_initial_state` (`model.cc:200-218`)
sets `mIDToRollback` and `_Exit`s.  The parent loops when the id is its
own, and otherwise exits too, so nesting is designed in.  -g replays
every graph from this one snapshot (`beginExecution`, then replay).  There
is no replay-based checkpoint in randomized execution: each execution is fresh.

Memory: `MEMALLOC`/`model_malloc` is the shared mmap (`snapshot.cc:84-110`).
It holds `ModelChecker` (`model.h:69`), `TrustDriver`, `SCCheck`,
`RaceSet`, the sysfutex `waitq`s, `PVec`s and `ModelVector`s.  Everything
else (snapshot heap, globals, glibc heap, thread stacks, TLS) is copied by
fork.

### 3.2 Snapshot at the window start (nested fork)

Mechanics: at a quiescent point inside `switch_thread`, call a
`take_snapshot` that creates a **new** fork-loop context and stack.
`private_ctxt` is a single static (`snapshot.cc:70`), and re-entering it
would restart the outer loop's code on its dead stack.  The execution
process E becomes the window parent W, and each window execution is a child
of W.  The rollback id is the window's; "abort window" rolls back to the
outer id, and W exits.  Fixes required:

1. **Helper pthreads.**  With `TLS` (`config.h:40`) every user thread has a
   parked real pthread (`threads.cc:276-360`, `setup_context`).  In a fork
   child those kernel threads do not exist.  `Thread::freeResources`
   (`threads.cc:453-461`) unlocks `mutex2` and `real_pthread_join`s.
   **Verified hang**: a standalone test that joins, in a fork child, a
   thread created before the fork blocks forever (glibc 2.43).  In window
   children, never join pre-window helpers (mark them freed).
   Separately, a prefix thread that *finishes* in a window child returns
   through glibc's `start_thread` epilogue on the main OS thread with the
   dead helper's descriptor.  The finish is driven by the TLS destructor
   (`tlsdestructor`, `threads.cc:320-335`), which must still fire.
   **Unverified**: a second experiment showed glibc 2.43 does *not* move
   pre-fork stacks into the reuse cache, but I did not check whether the
   key-specific data survives fork.  This must be the first snapshot test.
2. **Kernel objects** are shared by W and every window child: modelled pipe
   and eventfd buffers (data written in the prefix and still unread), epoll
   instances and interest lists, file offsets (only read-only regular files
   are rewound, `snapshot.cc:124-160`), and the per-execution program-output
   tmpfile (`common.cc:87-110`, opened after the snapshot, so W's file is
   shared).  Options: at window open, drain each non-empty modelled pipe
   into a buffer, and in each child recreate it (`pipe2`/`eventfd` +
   `dup2` onto the same fd numbers) and refill it.  Give each child its own
   output file, seeded with W's prefix output.  Refuse windows when an
   escaped channel has a live external peer.
3. **Model-heap state that is per-execution** must be saved at window open
   and restored at the start of each window child (a `WindowBase` record):
   `ModelChecker::curr_thread_num`, `chosen_thread`, `checkfree`,
   `collect_step`, `break_execution` (`model.h:83-95`); all `TrustDriver`
   per-execution fields (§2.1), as of window start after adoption; and
   `waitq` contents (`sysfutex.cc:53-80`), unless step 2 removes them.
   Snapshot-heap pointers stored there (`execAct`, `chosen_thread`) stay
   valid, since a fork child has the same addresses.
4. RNG: `srandom(get_nanotime())` after the snapshot (`model.cc:830`) must
   become a controller-owned, explicitly seeded RNG (determinism,
   mcp-interface.md §1).

Outside every snapshot (model heap, or another process): the TrustDriver's
exploration stack, `seenHashes`, recorded end-state graphs, statistics
(`stats`, `trust->num*`), the window registry (id → snapshot id, prefix
decision log), and the controller connection.  The protocol fd is opened
before the first snapshot and inherited.  Only one process runs at a time,
so plain `read`/`write` on it is safe, but **no stdio buffering**: a
`FILE*` buffer in process memory would be duplicated or lost across forks.

### 3.3 Replay variant (first implementation)

Record the prefix decisions (thread order, rf by seq number, spurious and
timeout decisions).  Each window execution forks from the *initial*
snapshot, replays the prefix with forced decisions (the TruSt replay
machinery already forces both), adopts it, and explores.  It costs prefix
length per window execution, but none of §3.2's issues apply (it is what
-g does today).  It also serves as an oracle: the nested-fork version must
give identical window results.

## 4. Scheduler / controller hook

Where choices happen today:

| choice | randomized execution | -g |
|---|---|---|
| next thread | `handleChosenThread` (`model.cc:786-818`): `chosen_thread` from `take_step`→`action_select_next_thread` (RMW continuation, CREATE→child, `execution.cc:2249-2265`) or the writes-first heuristic (`model.cc:531-547`); else `get_next_thread` → `Scheduler::select_next_thread` (`schedule.cc:212-255`) → `RandomScheduler::selectThread`; sleepers by earliest deadline | `get_next_thread` → `TrustDriver::selectThread` (`model.cc:271-272`, `trust.cc:412-523`): replay order, then structural `next_P`; sleepers only when nothing runs; `resumable_timeout` |
| rf | `RandomScheduler::selectWrite` in a filter loop (`execution.cc:786-821`) | `scFeasible` filter + `chooseRF` (`execution.cc:738-768`, `trust.cc:947-1040`) |
| notify victim | `RandomScheduler::selectNotify` (`execution.cc:966`) | n/a (the word encoding) |
| spurious cond wakeup / timed-wait expiry / sleep | `waitShouldFail`, `randomizeWaitTime`, `shouldSleep`/`shouldWake` (`execution.cc:272-277,892,904,1254`) | sleep set + `selectThread` |
| weak-CAS failure | `weakCasShouldFail` (`execution.cc:1335`) | replayed `TEvent::spurious` / `TW_WEAKFAIL` |
| timeout of a timed primitive | vclock deadline (in the primitive) | `trust_timeout` (in the primitive) |
| end of execution | `finish_execution(execution_number < -x)` (`model.cc:592`) | `trust->endExecution` (`model.cc:583`) |

Smallest pluggable interface (a generalization of `RandomScheduler`, `randomsched.h`).
It lives in the model heap so that it survives rollbacks:

```
class Controller {
 public:
  // threads that may run now (enabled, plus sleepers that may wake);
  // NULL: none (execution ends or deadlocks)
  virtual Thread *pickThread(ModelExecution *ex, const ThreadSet &runnable,
                             const ThreadSet &wakeable) = 0;
  // feasible rf candidates, already filtered (r_modification_order, SC)
  virtual ModelAction *pickRF(ModelAction *read, const ActVec &feasible) = 0;
  // binary nondeterminism: weak-CAS spurious failure, timed-wait timeout,
  // spurious wakeup; kind + site identify it
  virtual bool pickBool(ChoiceKind k, ModelAction *at) = 0;
  virtual void onAction(ModelAction *a) {}            // beginAction/endAction
  virtual bool onExecutionEnd(ExecStatus s) = 0;      // more executions?
};
```
* `RandomController` = today's `RandomScheduler` plus the writes-first and
  CREATE→child heuristics, now moved out of `model.cc`/`execution.cc`.
  Lazy rf filtering stays as a fast path: `pickRF` may be called with the
  unfiltered set and a "validate" callback.
* `TrustController` wraps `TrustDriver`.  `beginAction`/`endAction`/
  `onNAWrite`/`onThreadCreate` are the `onAction` family.
* `ScriptController` (interactive or scripted) answers each pick over the
  line protocol and records a decision log.  That log is also the prefix
  for §3.3.  `state`, `candidates` and `choose` from mcp-interface.md §3.2
  map directly onto `pickThread`/`pickRF` arguments.
* A window = `ScriptController` or `RandomController` for the prefix, then
  `TrustController` after `adoptPrefix`, then back.  The global `trust`
  pointer stays the *driver* pointer.  A separate `mode` flag replaces its
  use as the encoding switch, and most `if (trust)` sites disappear with
  unification (§1).

## 5. Order of work

Each step lands separately and ends with the regress suite
(`test/regress/run.sh`, 238 files, both randomized execution and `-g` EXPECT lines) and
the GenMC comparison (`test/trust/compare.py`) unchanged unless stated.

1. **Randomized runs on the unified encodings, with no change in verdicts on
   the regress suite.**
   1a. Add `AWAIT` (pending action plus enabledness = "a region location
       has an mo-later write", reusing `region_reads_latest`).  Use it in
       randomized execution for `prim_wait` (barrier, once, rwlock) and `cxa_guard`.
       Drop the randomized execution-only rwlock exchange and `fetch_add(0)` variants
       (`pthread.cc:504-523`).  *Accept*: regress unchanged; the barrier,
       rwlock and once deadlock tests still report deadlocks.
   1b. Mutex, spinlock, timed lock: the -g word in `pthread_mutex_t` with a
       `while (!cas) AWAIT` loop.  *Accept*: regress; the
       recursive/errorcheck/static-initializer tests.
   1c. Condition variable: the -g group word.  Spurious wakeup becomes a
       policy that returns from `AWAIT` and leaves the group.  Remove
       `ATOMIC_WAIT/TIMEDWAIT/NOTIFY*` handling from `process_mutex`.
       *Accept*: regress; the lost-wakeup tests still fail in randomized execution.
   1d. Futex and semaphore: the -g encoding.  Delete `waitq`, which also
       removes the model-heap per-execution state.  *Accept*: regress;
       libstdc++ `atomic::wait` and semaphore tests.
   1e. Join `tj_done` written in both modes; pipe and poll waits on `AWAIT`;
       `chan_load` as a plain load.  *Accept*: regress; pipe and eventfd
       deadlock tests.
   Also measure randomized execution throughput on a few benchmarks: accept at most a 2x
   slowdown, or keep fast paths.
2. **Quiescence and frame records.**  One spin-record format
   (`cmodelint.cc:419-462`); a per-thread runtime-depth counter;
   `can_switch()`.  Split `trust` into driver and mode.  *Accept*: regress;
   a debug flag that asserts `can_switch()` is true at chosen points in the
   tests.
3. **Controller interface** (§4), with Random and Trust controllers behind
   it and a seeded RNG.  *Accept*: regress and GenMC counts identical; a
   randomized execution re-run from its decision log reproduces the same trace
   (hash of `action_trace`).
4. **Prefix adoption with replay restart** (§2.2, §3.3): `-g` with
   `--window-after=N` (randomized execution N events with seed S, then explore).
   *Accept*: (i) N=0 gives the plain -g counts on the GenMC corpus.
   (ii) Oracle: for litmus tests, the number of complete window executions
   equals the number of full -g executions whose first N events
   (thread, idx, rf) equal the recorded prefix.  This needs a
   `printGraph`-based filter script.  (iii) A prefix write that is not
   mo-latest is still read by some window execution (a test built for this).
5. **Clocks across the switch** (§1.8).  *Accept*: a test whose timed wait
   spans the switch sees monotone `clock_gettime` per thread.
6. **Stop conditions and window completion** (`selectThread`,
   `finishRunExecution`, `blocked_is_deadlock`).  *Accept*: tests with
   per-thread stops (N events, a function return); a deadlock inside the
   window is still found; stopped threads are never reported as blocked.
7. **window → randomized execution** (§2.4): record end-state graphs, replay one, flip the
   mode, continue randomized execution.  *Accept*: a test whose bug needs one specific
   window outcome followed by a later interleaving is found by
   window→randomized execution with a fixed seed.  A second test continues randomized execution after a
   window and checks the SC caveat (expected to need lazy SC in randomized execution,
   or a documented restriction).
8. **Nested fork snapshot** (§3.2), behind the same interface as step 4.
   Order: the TSD/thread-finish experiment first; then no join in window
   children; `WindowBase` save/restore; output file per child; kernel
   channel recreation (or refusal).  *Accept*: every step-4/6/7 test gives
   identical results with replay and with the snapshot; a stress test with
   threads created and finished inside windows, a non-empty pipe at window
   start, and output printed in the prefix.
9. **Line protocol + Python client**: `random`, `run_until`, `state`,
   `candidates`, `choose`, `window(stops)`, `explore(budget)`,
   `continue(end_state)`, `checkpoint/restore`.  *Accept*: a scripted
   session (randomized execution → window → randomized execution → window) on a queue example reproduces
   the same output twice with the same seed.
10. **Lazy SC in randomized execution** (genmc-mode.md §4.3 plan; §1.4 here), if
    step 7 shows the SC caveat matters.  *Accept*: regress; no SC-related
    window prunes on the SC litmus set.

## 6. Open questions / unclear from the code

* Whether every randomized execution (C11 29.3, S = execution order) prefix is
  RC11-psc-consistent.  If not, the adopted prefix fails `SCCheck` and the
  window is empty.
* How -g treats mixed-width overlapping atomics.  No handling was found in
  `trust.cc`.
* Whether a prefix thread can finish inside a fork-snapshot child (TSD
  after fork; §3.2.1).
* genmc-mode.md §3.3 describes per-thread malloc arenas; the code has none.
* Whether `applyBackRev` keeps a window-materialized `TK_NAWRITE` of a
  prefix plain store when the revisit needs it (§2.2).
