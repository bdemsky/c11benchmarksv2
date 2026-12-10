# C11Tester agent interface: Python library, conflict reporting, reach

Status: research and design proposal (2026-12-08).  Nothing here is
implemented.  It extends `doc/mcp-interface.md` (sessions, controller hook,
candidates, windows, profile) and relies on `doc/genmc-mode.md` (TruSt mode,
replay from scratch).  Claims about the runtime were checked against the
source on this date; file and function names are given so they can be
re-checked.  Cost figures marked *estimate* were not measured.

Terms used throughout:

* **plain access**: a non-atomic load or store instrumented by CDSPass as
  `cds_load{8,16,32,64}(addr)` / `cds_store*(addr)` (`librace.cc`).  It is
  checked against shadow memory but is not a `ModelAction` and not a
  scheduling point.
* **visible operation**: anything that goes through
  `ModelChecker::switch_thread` (atomic access, fence, lock, thread
  operation).  Every thread that is not running is parked with exactly one
  pending visible operation.
* **epoch** of a plain access: `(thread, k)` where `k` is the index of the
  thread's last visible operation before the access.  This is all the shadow
  word stores about an access (thread id plus that operation's sequence
  number).
* **conflict**: two accesses by different threads to overlapping bytes, at
  least one a write.
* **token**: a self-contained description of an execution prefix (the
  schedule and the reads-from choices) that replays it exactly.

---

## 1. Summary of recommendations

**Q1, hb-ordered pairs.**  Report them, but as a labelled class, not mixed
with races.  Every conflict carries a relation: `race` (a plain access is
involved and the pair is unordered), `concurrent` (both atomic, unordered),
or `ordered`, with the synchronization edge that established the order.
Ordered pairs are split by what the order depends on: thread create/join
(dropped by default, counted only), a mutex (kept, ranked low), or a
reads-from edge on an atomic (kept, ranked just below races).  The last class
is the one the user describes: a pair whose order exists only because one
acquire load read one particular release store.  The runtime cannot label the
edge today, because clock vectors keep no provenance; it needs a small
per-thread log of clock increases (section 2.1).

**Q2, plain accesses the detector did not flag.**  Report them from the
shadow word at the moment of the second access, as aggregate counters keyed
by source sites, not as per-event records.  The shadow word already holds the
previous writer and reader; the only new steady-state work is a branch on
"previous access was by another thread".  Three gaps need runtime support:
atomic reads are not recorded in shadow memory (so an atomic read followed
by a plain store is invisible, the open item C6 in `genmc-mode.md`); the
earlier access has no source location (only an epoch); and plain accesses
cannot be paused at.  Recommended: record atomic reads in shadow memory
(negligible cost), name the earlier access by its epoch and resolve its exact
site on demand by replaying with a watch on the address, and add an optional
watch that turns a chosen plain access into a scheduling point.  Do not log
every plain read with its source; the volume is too high and replay with a
watch gives the same information for the few locations the agent cares about.

**Q3, live subscription or pull.**  Pull is the primary interface: a fuzz
job is an iterator of execution summaries plus a conflict table that can be
queried at any time with a cursor.  The one live feature worth building is
`stop_on`: a declarative predicate evaluated inside the runtime that pauses
the run when it matches and hands back a live session at that state.  Python
callbacks per event are offered only as a thin wrapper over the iterator.
Events leave the runtime over one socket pair created by the Python library
and inherited by every forked execution; executions run one at a time, so
writes need no locking.  The conflict table lives in the runtime's shared
(non-snapshotted) heap and is served over the same socket; tokens and final
tables are written to a run directory by the Python side, never by the
runtime.

**Q4, what a conflict must carry.**  Both accesses with site
(`file:line:col`, function, short stack), operation and memory order, thread
(structural path), event id, value; the location with a symbolic name; the
relation and the establishing edge; reads-from status for write/read pairs
(read it, was a candidate, was excluded and why); statistics; and a witness
execution id whose token can be fetched.  `reach(conflict)` replays the
largest prefix of the witness that contains neither access nor anything
causally after them.  For an unordered pair that state has both operations
pending.  For an ordered pair it cannot, and `reach` says so: it returns the
state before the first access with the second thread stopped at the event
that depends on it (usually the acquire load), which is exactly where the
agent should look at `candidates` or start a window.  Conflicts without a
usable witness go through a heuristic search in the RaceFuzzer style (hold
the first thread that arrives, drive the others), which returns a structured
failure report when it does not get there.

**Q5, deduplication and ranking.**  The key is the unordered pair of static
sites plus the kind of location, never addresses or thread ids.  The runtime
keeps one record per key with counters and sends an event only when a key is
new or its class changes (first seen unordered, first seen in the opposite
order, first new synchronization edge).  A hot loop therefore costs counter
increments and no output.  Ranking: races first; then ordered pairs that
depend on one reads-from edge, highest when a plain access is involved or
when the synchronizing read had other candidates; then weak atomic pairs
whose reads-from varied or has unexplored candidates; then pairs correlated
with failing runs; rarity breaks ties.  Each conflict carries the reasons for
its rank as text, so the agent can re-rank in Python.

**Q6, API shape.**  A Python package `c11tester` is the interface.  Six
object types (`Program`, `FuzzRun`, `Conflict`, `Session`, `Execution`,
`CheckResult`) and about a dozen methods.  It owns the build, the process,
the protocol, symbolization (DWARF is read in Python, not in the runtime),
and artifact storage.  The MCP server holds these objects by id and exposes
eleven tools that each call one method and return its brief text form.
Section 3 has the sketch.

**Cross-cutting recommendation.**  Agent-driven fuzzing should record every
execution in the TruSt graph format (`TEvent` in `trust.h`) and run with the
`-g` runtime configuration (canonical thread ids, per-thread allocation
arenas, lazy SC), with a random controller in place of the exhaustive driver.
Then one token format serves fuzzing, interactive sessions, `reach` and
windows, and a state reached by fuzzing can be handed to the model checker.
Today the two modes differ in ways that break this (section 4, item 1).

---

## 2. Details per question

### 2.0 What the runtime gives us today

These facts constrain everything below.

| fact | where | consequence |
|---|---|---|
| One process per execution: the snapshot parent forks, the child runs one execution and exits, the parent forks again.  `ModelChecker` and everything `model_malloc`ed live in a `MAP_SHARED` region and persist. | `snapshot.cc` `fork_loop`, `createSharedMemory` | Descriptors opened before the first fork are shared by all executions.  Persistent tables must be `MEMALLOC`.  A crashed child ends the whole run today (the parent exits when no rollback was requested). |
| User threads run on real pthreads (helper threads, for TLS) with context switches. | `threads.cc` | A mid-execution `fork` would not clone them.  Checkpoints must be replay, as `genmc-mode.md` already assumes. |
| Thread choice and reads-from choice go through `Fuzzer::selectThread` / `selectWrite`; `-g` bypasses them with `if (trust)` branches (`TrustDriver::selectThread`, `chooseRF`). | `fuzzer.h`, `schedule.cc`, `model.cc` `get_next_thread`, `execution.cc` `process_read` | The controller hook has a natural place.  `Fuzzer::has_paused_threads()` already exists as a stub. |
| In fuzzing mode a pending relaxed or release store, thread create/start/finish is always run first. | `model.cc` `getNextThread` (`chosen_thread`) | A state with such a store pending is never a choice point.  A controller must disable this, as `-g` does. |
| Fuzzing is not reproducible: each execution reseeds with `get_nanotime()`; sleep and timed-wait decisions read the clock. | `model.cc` `startChecker`, `fuzzer.cc` | There is no seed option.  Replay needs recorded decisions, not a seed. |
| In fuzzing mode `process_read` picks a random member of `build_may_read_from` and checks `r_modification_order` only for that pick; in `-g` it filters all candidates first. | `execution.cc` `process_read` | In fuzzing mode the candidate set is an over-approximation unless we pay for the full check. |
| Atomic sites are strings: CDSPass passes `DebugLoc::print` output (`file:line:col`, with an inlined-at chain) as `position`. | `CDSPass.cpp` `getPosition`, `cmodelint.cc` | Atomic events have a source site for free. |
| Plain accesses pass only the address.  No position, no value. | `CDSPass.cpp` `instrumentLoadOrStore`, `librace.cc` | The site of a plain access is the return address of `cds_load/store`, available in the slow path at no cost. |
| Shadow memory: one 64-bit word per application byte: last write `(tid, clock)`, one read `(tid, clock)` (expanded to a vector for concurrent readers), one "write was atomic" bit.  All 64 bits are used. | `datarace.h` | No room for a site or a watch bit.  Only the last write and the last unordered reads are kept, as in FastTrack. |
| Atomic reads check the shadow word against a plain last write but record nothing; atomic writes overwrite the word and clear the read. | `datarace.cc` `atomraceCheckRead`, `atomraceCheckWrite` | Atomic-read then plain-write is not detected.  Atomic/atomic conflicts must come from the action lists (`obj_thrd_map`, `obj_wr_thrd_map`), which have full information. |
| A race report has a stack only for the second access; the first is `(thread, clock)`.  Races are deduplicated by the second access's backtrace in a persistent set, so only the first execution that hits a race reports it. | `datarace.cc` `reportDataRace`, `race_hash`, `raceset` | Later executions with the same race produce nothing, so today a race has one witness at most. |
| `-g` replay identifies events by `(ctid, idx)`, forces thread order and rf from the top graph, verifies kind, order and location, and prunes on mismatch.  Thread order comparisons use structural thread paths. | `trust.cc` `selectThread`, `beginAction`, `chooseRF`, `threadCmp` | This is already a deterministic replayer for a graph.  It is what `reach` needs. |
| Windows (non-revisitable prefix plus per-thread stops) are designed but not built. | `genmc-mode.md` section 9 | `model_check` from a reached state depends on phase 5. |
| CDSPass omits plain reads followed by a write to the same address in a block, accesses to non-escaping allocas, reads of constant globals, and vtable accesses; `cds_func_entry/exit` are emitted but empty in the runtime. | `CDSPass.cpp` `chooseInstructionsToInstrument`, `cmodelint.cc` | Plain conflicts are those of the optimized code, as with ThreadSanitizer.  A shadow call stack is available cheaply if we fill in `cds_func_entry/exit`. |

### 2.1 Q1: ordered pairs

**Why include them.**  A weak-memory bug in a lock-free structure is rarely
a pair that fuzzing sees unordered.  The typical shape is: thread A
initializes a node with plain stores, then publishes it with a store; thread
B loads the pointer and reads the node.  In almost every run the plain pair
is ordered, through the publication.  The bug is that the publication is
`relaxed`, or the load is, or B can read an older pointer.  An interface that
shows only unordered pairs shows nothing until the bug has already fired.
The useful question is "what is this order made of?".

Predictive race detectors ask the same question for locks: Causally-Precedes
[CP], WCP [WCP] and DC/Vindicator [DC] report pairs that are HB-ordered in
the observed trace but can be reordered.  They do it by weakening HB, with
soundness arguments that do not carry over to C11 atomics.  We do not need a
prediction: we have a model checker.  The profile only has to nominate
pairs; `reach` plus a window decides.  That is the two-phase structure of
RaceFuzzer [RaceFuzzer], Maple [Maple], Razzer [Razzer] and Snowboard
[Snowboard]: a cheap, imprecise phase proposes pairs, an active phase tries
to realize them.  Imprecision in phase one costs time, not correctness, so
the nomination can be generous as long as it is ranked.

**Classes.**

| relation | meaning | default |
|---|---|---|
| `race` | plain access involved, unordered | always reported; it is a bug |
| `concurrent` | both atomic, unordered | reported; ranked by reads-from behaviour (2.5) |
| `ordered/rf` | ordered, and the last edge into the later thread is a reads-from on an atomic (release store or RMW to acquire load, or an acquire fence) | reported, ranked high |
| `ordered/lock` | last edge is unlock to lock on mutex `m` | reported in one line with the lock's name, ranked low |
| `ordered/thread` | last edge is create to start, or finish to join | counted, not listed unless asked |

For `ordered/rf` the record names the edge: writer event and site, reader
event and site, both memory orders, the location, and how many candidates
that read had.  If the read had more than one candidate, an execution in
which it reads another write and the pair is unordered very likely exists,
and for a plain pair that is a race.  If it had one candidate, the order
still depends on the schedule up to that read.  A pair that is `ordered/rf`
in some runs and `ordered/lock` or `ordered/thread` in others is more robust
than it looks; the record keeps the set of edge classes seen.

In `-g` mode a mutex is an RMW on a lock word, so a lock-ordered pair would
appear as `ordered/rf` on that word.  Lock words must be recognized (the
runtime knows them) and mapped back to `ordered/lock`.

**Noise.**  Three measures keep ordered pairs from drowning the rest:
`ordered/thread` is off by default (initialization before `pthread_create`
generates most ordered pairs in a typical harness); deduplication is by site
pair (2.5), so a loop contributes one record; and the default listing is the
top N by rank with a count of the remainder per class.

**Runtime support: hb provenance.**  Clock vectors say that A's event at
clock `c` happens before B's current event, not why.  Add a per-thread
**sync log**: whenever a merge raises thread B's component for thread A
(`ModelExecution::read_from` for acquire reads, the acquire-fence merge in
`process_read`/`process_fence`, `process_mutex`, thread start and join in
`process_thread_action`), append `(B's seq, A, new clock, cause)` where the
cause is the pair of actions.  The edge that ordered access `(A, c)` before
B is the first entry in B's log whose clock for A is at least `c`: a binary
search, done only when a cross-thread pair is recorded.  If that edge came
from a third thread C, the chain continues in C's log; report the last edge
and the chain length, and the full chain on request.  Cost: the merge already
visits every component; the log grows by at most one entry per component
that increases per synchronization.  It is snapshot-allocated and dies with
the execution.

### 2.2 Q2: plain accesses the race detector did not flag

**What is and is not available.**  When a plain access reaches
`raceCheckRead*/raceCheckWrite*`, the shadow word gives the previous write's
`(thread, epoch)` and, for a write, the previous reads.  The code compares
clocks and reports a race or silently updates the word.  The ordered,
cross-thread case is therefore detected and thrown away.  The reads-from
source of a plain read is exactly the previous write in the shadow word at
that moment; it is known, just not kept.

Limits, stated plainly:

* Only adjacent conflicts are visible: the last write and the last
  not-yet-subsumed reads.  An older write hidden by a newer one is not.
  ThreadSanitizer has the same limit (a few shadow cells per 8 bytes) and it
  is the right subset: adjacent pairs are the ones one reordering can flip.
* The earlier access has an epoch, not a program counter.
* The value read or written is not passed to the runtime.
* Accesses removed by the optimizer or omitted by CDSPass do not exist.
* Atomic reads leave no trace in shadow memory.

**Recommendation, in three parts.**

1. *Aggregate at the access, keyed by site.*  In the slow path (previous
   access by another thread) update the conflict table: key `(site of the
   earlier access, site of this access)`, relation from the existing clock
   comparison, edge from the sync log if ordered.  The later site is
   `__builtin_return_address(0)` of `cds_load/store`.  The earlier site is
   named by its epoch: "plain store by `T0.1` after `T0.1#9` (store.rel
   `tail`, `queue.c:40`)".  The visible operation has a position string, so
   this is a stable source-level key without storing anything per access.
   Steady-state cost on the fast path: one extra compare of the thread id
   already extracted from the shadow word.  Slow path: one hash update in
   the shared heap.

2. *Exact site of the earlier access by replay.*  When the agent asks for
   it (`conflict.resolve()`, and automatically for the top few), replay the
   witness with a **watch** on the address: every plain access to a watched
   address logs `(thread, epoch, pc, read or write)`.  This costs one
   replay per request and nothing otherwise.  It is the rr/Pernosco division
   of labour [rr][Pernosco]: record little, recompute detail during replay.
   ThreadSanitizer instead logs every access to a per-thread circular
   buffer and restores the earlier stack from it (`history_size`)
   [TSan-flags]; that costs a store per access on every run and loses old
   entries.  We can add
   the same ring later if resolve latency turns out to matter (*estimate*:
   16 bytes written per plain access).  A second shadow word holding site
   ids is the worst option: it doubles shadow memory, which is already 8
   bytes per byte.

3. *Record atomic reads in shadow memory.*  `atomraceCheckRead` should store
   the read `(thread, clock)` exactly as a plain read does, and
   `atomraceCheckWrite` should stop discarding read information that it has
   not checked.  Then a later plain store sees the atomic read and reports
   the race (closing C6), and plain/atomic conflicts enter the table.  Cost:
   one shadow store per byte of an atomic load, next to a context switch
   through the scheduler; negligible.  The clock comparison needs the same
   care as `ATOMCLOCK` for writes.

**Stacks.**  For the later access, `backtrace()` is taken only when a race
is reported.  Do the same when a conflict key is created (first occurrence),
not on every occurrence.  Filling in `cds_func_entry/exit` to maintain a
per-thread shadow call stack would make stacks for atomic events cheap too
(*estimate*: two stores per instrumented call); TSan does this for the same
reason.

**Values.**  For a plain store the new value can be read from memory right
after the store when a watch is armed; for a plain load, at the load.  Only
in watched replays.  The aggregate table has no values for plain accesses.

**Pausing at a plain access.**  Plain accesses are not scheduling points, so
"both conflicting operations pending" has no meaning for them today.  Two
answers, both useful:

* The enclosing visible operations.  The state "T1 is at the visible
  operation that precedes its plain store, T2 at the one that precedes its
  plain load" is reachable with no new mechanism and is the right start for
  a window, because race detection in the window does not depend on how
  plain accesses interleave between visible operations (hb decides).
* A watch that yields.  When armed for a site and address, `cds_load/store`
  call `switch_thread` with a new action type that is a pure scheduling
  point: no memory-model effect, and not counted in the thread's event
  index, so event identities and tokens do not shift.  CHESS did the same:
  it places scheduling points at synchronization operations, which is
  sound only for race-free programs, so it runs a race detector and treats
  the racing accesses as further scheduling points [CHESS] (from memory of
  the paper; not re-read).  This is for the agent that wants to see the two
  accesses side by side and step them by hand.  Cost when no watch is
  armed: one load and branch on a global flag per plain access.

### 2.3 Q3: live subscription or pull

**Process model and transport.**  The Python library creates a
`socketpair`, starts the instrumented program with the child end at a known
descriptor (announced in the `C11TESTER` options), and speaks newline
delimited JSON.  The descriptor is inherited by the snapshot parent and by
every execution child.  Because the parent sits in `waitpid` while a child
runs, exactly one process uses the socket at a time.

Who answers:

* A *paused* execution blocks in the controller hook reading commands.
* A *free-running* job (fuzzing, model checking) checks the socket without
  blocking at the end of each execution, and optionally every N events, for
  `stop`, `status` and table queries.  Query latency is at most one
  execution.
* The *snapshot parent* reports abnormal child exits (signal, kill by the
  watchdog) so that a crash becomes an event with a witness rather than the
  end of the run.  This needs a change in `fork_loop`, which today exits
  when the child did not ask for a rollback.

Job parameters, the conflict table, retained execution graphs and the
protocol state live in a `MEMALLOC` object so that they survive rollback,
like `TrustDriver`.

Alternatives considered:

| channel | verdict |
|---|---|
| Socket pair, runtime answers queries | Recommended.  Ordered, flow-controlled, no layout to keep stable. |
| Python maps the runtime's shared region | Rejected.  It would need a named mapping, a frozen binary layout and locking against a writer that can be killed at any instruction. |
| Runtime writes files | Rejected for the runtime (it avoids libc I/O inside the model).  The Python side writes the run directory. |

**What flows.**  Per finished execution, one summary line: id, status,
length, outcome if defined, bug keys, number of new conflict keys.  Per new
or reclassified conflict key, one line.  Nothing per event.  Volume is
bounded by executions plus distinct site pairs, so a blocking write cannot
stall the runtime for long and a slow reader is harmless.

**Why pull first.**  The consumer is an LLM agent or its script.  An agent
acts between tool calls; it cannot be interrupted mid-thought by a
notification.  MCP's own mechanisms for long jobs are still moving:
progress notifications exist, but tasks were experimental in the 2025-11-25
specification and became an extension in 2026-07-28, which also replaced
resource subscriptions and made the protocol stateless, with cross-call
state carried by "server-minted handles passed as ordinary tool arguments"
[MCP].  Explicit job and session ids plus a status tool are the portable
baseline and are what this design uses.  A script wants a loop it controls.  And a
per-event Python callback costs a round trip per event (*estimate*: tens of
microseconds), which is acceptable for an interactive session of hundreds of
events and not for a million-event fuzzing job.

Pull, as Python:

```python
run = prog.fuzz(runs=5000, seed=7)          # returns at once; runs in the background
for ex in run:                               # one ExecutionSummary per finished execution
    if ex.bugs: break
new = run.conflicts(since=cursor)            # anything new or reclassified since the cursor
run.stop()
```

**The live feature that matters: `stop_on`.**  What the agent wants from
"being notified" is to act on the state, not to read a message.  So the
filter runs in the runtime and a match pauses the execution:

```python
run = prog.fuzz(runs=5000, seed=7,
                stop_on=c11.new_conflict(rel="ordered/rf", file="queue.c"))
hit = run.wait()                             # Stop(conflict=..., session=<paused Session>)
hit.session.candidates(hit.conflict.b.thread)
```

`stop_on` predicates are a small closed set: bug, new conflict key matching
a filter, a pending operation matching a site, an event count.  They are the
same predicates `run_until` takes (2.4).  The match happens right after the
second access, so the session is paused just *after* the conflict; for
"before both", call `reach` on it, which replays.

Callbacks, for scripts that want them, are a reader thread over the same
stream: `run.subscribe(on_conflict=f)`.  They observe; they cannot pause.

**Parallelism.**  Fuzz jobs scale by running one runtime process per core
with different seeds.  Because conflict keys are source-level, the Python
side merges the tables.  A shared-memory design would have made this harder.

### 2.4 Q4: what a conflict carries, and `reach`

**Identities.**  All identifiers are meaningful and stable across
executions of the same build; guidance for agent tools favours names an
agent can reason about over opaque ids [AnthropicTools].

* Thread: structural path, `T0`, `T0.1`, `T0.1.0` (creation index within the
  parent).  `trust.cc` already orders threads this way (`threadCmp`).
* Event: thread plus index among its visible operations, `T0.1#14`.  This is
  `(ctid, idx)` of `TEvent`.  Plain accesses are `T0.1#14+` (in the epoch
  after event 14), with a program counter once resolved.
* Site: `queue.c:88:12`, shortened to `queue.c:88` when unique.  With
  inlining the leaf location is the name and the inlined-at chain is the
  first stack frames.
* Location: symbol plus offset for globals (`q.tail`), allocation site plus
  offset for heap (`malloc@queue.c:31 by T0 +8`), thread plus function for
  stack.  The address is secondary.  ThreadSanitizer's reports describe
  locations the same way [TSan-report].  Heap naming needs the allocation
  hook that `-g` mode already has to record the caller.

**Fields.**

```
conflict c7   rank 2  ordered/rf
  loc   node.value   heap malloc@queue.c:31 by T0.1, +0, 4 bytes
  a     T0.1#8+  plain store            queue.c:34  enqueue()      [after T0.1#8 load.acq tail queue.c:33]
  b     T0.2#15+ plain load             queue.c:90  dequeue()
  via   T0.1#9 CAS.rel next queue.c:40  ->  T0.2#14 load.acq next queue.c:88   (read had 2 candidates)
  seen  412 times in 37/1000 runs; always a before b; edge classes: rf
  why   plain access protected by one rf edge; the acquire load could also read T0#3 (init)
  witness x412 (58 events)
```

As data: `id`, `rel`, `loc{name,addr,size,kind,alloc}`,
`a`/`b{thread,event,site,fn,op,order,value,stack[<=3]}`,
`via[{kind,from,to,candidates}]`, `rf` (for a write/read pair: `read`,
`candidate`, or `excluded` with the reason from `r_modification_order`),
`stats{count,runs,of,orders_seen,edge_classes,rf_hist}`, `why[]`, `witness`.
The brief text form above is what the MCP tool returns; the fields are what
Python gets.  Stacks beyond three frames and the hb chain are fetched on
request.

**Token.**  A token is the witness graph in `TEvent` form (per event: thread
path, index, kind, order, site, rf as an event id), plus the build id of the
binary, program arguments and runtime options.  It is a file in the run
directory, so it survives the server and can be handed to another agent.
Coyote's trace files (`coyote replay prog.dll X.trace`) and rr's trace
directories play the same role [Coyote][rr].  A token does not depend on addresses: replay matches events
by thread and index and checks kind, order and site; a mismatch is reported
as the first divergent event.  GenMC replays from scratch in the same way
[GenMC].

Two sources of irreproducibility remain and are detected, not fixed:
programs that are not deterministic given their reads (time, `rand`,
uninstrumented I/O), and address-dependent behaviour.  The second is why the
recording configuration should use `-g`'s per-thread arenas.

**`reach(conflict)` with a witness.**  Let G be the witness graph and a, b
the two events (for plain accesses, the next visible events of their
threads, or the accesses themselves under a watch).

1. Cut: K = all events of G that are not a, not b, and not `porf`-after
   either (`porf` is program order plus reads-from, already computed by
   `TrustDriver::computePorf`).  K is closed under `porf` predecessors.
2. Replay K with the existing replay scheduler, restricted to K: a thread
   whose next recorded event is outside K is not scheduled.  Every rf is
   forced.  Because consistency is prefix-closed in the `-g` model
   (`genmc-mode.md` section 2), the replay cannot fail for a consistent G.
3. Hand control to the interactive controller.  The result reports what was
   achieved:
   * a and b unordered by `porf`: both are pending.  `both_pending: true`.
   * a `porf`-before b (every `ordered` conflict): b's thread is stopped at
     the first of its events that depends on a, call it d.  The result says
     `both_pending: false, a: pending, b: 6 events ahead, blocked at d =
     T0.2#14 load.acq next (reads T0.1#9 in the witness)`.  This is the
     interesting state: `candidates(T0.2)` shows what else d can read now,
     and a window from here with stops "T0.1 after a's function, T0.2 at b"
     asks the model checker whether b can run without a before it.

`reach` options: `before="both"` (default), `before="b"` (replay through a,
stop with b pending, for stepping the second access), `watch=True` (pause at
the plain accesses themselves).

**`reach` without a usable witness.**  This covers pairs the agent proposes
from reading code, pairs whose two halves were seen in different runs, and
tokens made stale by an edit.  The target is a pair of *specs* (site, kind,
optionally thread and occurrence number) and the search is the RaceFuzzer
loop [RaceFuzzer]: run under a random or PCT [PCT] policy; when a thread's
pending operation matches one spec, hold it; keep running the others until
one matches the other spec on an overlapping location; if every other thread
is blocked or finished, release the held thread and continue; give up at the
budget and retry with another seed.  Razzer and Snowboard do the same with
breakpoints at the two instructions [Razzer][Snowboard].  It is written in
the Python library on top of `run_until`; the runtime only needs `run_until`
with a hold set.

Failure is a result, not an exception, and says what to try next:

```
reach failed after 200 attempts (seed 1..200)
  a  store queue.c:40   pending in 200/200 attempts
  b  load  queue.c:88   pending in 0/200 while a was held
  cause: T0.2 blocks on mutex q.lock (held by T0.1) in 187; T0.2 finished first in 13
  closest: attempt 17, token x-r17: a pending, T0.2 pending lock q.lock queue.c:80
```

The causes distinguished: never pending, pending only in the same thread,
pending on different locations, blocked by the held thread, finished before
the other arrived, budget.  "Blocked by the held thread" usually means the
pair is ordered by a lock and the hypothesis is wrong, which is worth
knowing.

### 2.5 Q5: deduplication and ranking

**Key.**  `{site_a, op_a} x {site_b, op_b} x location kind`, unordered.
Location kind is the global symbol, or the allocation site and offset, or
"stack of function f".  Not the address (every node of a queue would be a
separate conflict) and not the thread (the same code in eight workers is one
conflict).  ThreadSanitizer suppresses a report whose stack was already reported
(`suppress_equal_stacks`) [TSan-flags];
C11Tester's `raceset` uses the second access's backtrace.  For exploration
the site pair is the better unit because it is what the agent will name in
`reach` and what coverage-guided concurrency fuzzers count: Krace's alias
coverage is pairs of instructions from different threads touching the same
memory [Krace]; Snowboard clusters potential memory communications by
instruction pair [Snowboard]; RFF counts a schedule as interesting when it
instantiates a reads-from pair no earlier schedule did, and favours rare
pairs [RFF]; Maple's
iRoots are short patterns of dependent accesses [Maple].  An optional
context depth (hash of the top k caller frames) splits a key when a helper
such as `atomic_load` wrapper hides the real site.

**Per-key record** (in the shared heap, fixed capacity, overflow counted):
occurrence count; number of executions; relation histogram; which execution
orders were seen (a first, b first); edge classes and distinct edge sites;
reads-from histogram for write/read pairs (read, candidate not chosen,
excluded); value set up to a small bound for atomics; first witness and
shortest witness; count in failing and in passing executions.

**Flood control.**  Counters are updated every time; nothing is emitted
unless the key is new or changes class.  Per execution, per key, only the
first occurrence can become a witness.  Listings are top N with per-class
remainders ("and 212 ordered/thread, 40 ordered/lock; ask with
rel=...").  This is how coverage-guided fuzzers stay quiet: only new
coverage is an event.

**Ranking signals**, strongest first.  Each one that fires adds a line to
`why`.

1. `race`.  Undefined behaviour; always at the top, and also reported as a
   bug.
2. `ordered/rf` with a plain access on either side: one reads-from edge
   stands between the program and a race.  Higher if that read had other
   candidates in some run; higher if the edge's site varies between runs.
3. Atomic write/read pair with a weak order on either side where the read
   observed a stale (not mo-latest) value in some run, or has a candidate
   that was never chosen (the frontier of `mcp-interface.md` 3.1).  RFF's
   result is that reads-from pairs are an effective guide for schedule
   exploration [RFF]; PCTWM argues the same for weak-memory depth [PCTWM].
4. Both execution orders seen for an unordered pair: confirmed concurrent.
   A pair always seen in one order is either ordered by something hb does
   not capture or under-explored; flag it for `reach` rather than rank it
   up.
5. Correlation with failure: the key, or one of its rf outcomes, is more
   frequent in failing executions than in passing ones, as in statistical
   debugging of concurrency bugs (CCI, Falcon) [CCI][Falcon].
6. Rarity: seen in few executions.  Hard-to-hit interleavings are where
   random testing leaves gaps (PCT's depth argument [PCT]).
7. Demotions: `ordered/thread`; pairs always inside the same lock; RMW/RMW
   pairs with `seq_cst` on both sides (counters); write/write pairs storing
   the same value.

Focus is a filter, not a signal: `conflicts(file=, fn=, var=)`.  The agent
knows what it is investigating; the tool should not guess.

### 2.6 Q6: API shape, rationale

* *Python is the interface; MCP is a view.*  An agent with a shell writes a
  loop once instead of spending a tool call and a context window per step;
  Anthropic's "code execution with MCP" makes the same argument for tools in
  general [AnthropicCode].  An agent without a shell gets the same
  operations as tools.
* *Few primitives.*  `step` takes an optional `rf`, which absorbs `choose`.
  `run_until` takes a policy with `only`/`exclude`/`hold`, which absorbs
  `pause`/`resume`.  A checkpoint is a token, and `restore` is `replay`,
  which is honest about the cost.  `minimize`, `classify`, `diff` and the
  heuristic `reach` are library code over the primitives.  Nekara is the
  precedent for a very small controlled-scheduling API (create, start and
  end an operation, context switch, block on and signal a resource) with
  strategies layered on top [Nekara]; Coyote selects strategies by name
  (`--strategy random|prioritization|...`, `--seed`) over the same core
  [Coyote].
* *Two renderings of every object.*  `brief()` is bounded text for a model;
  attributes are data for a script.  Lists are paginated with explicit
  remainders, and truncation messages say how to get the rest.  This follows
  the published guidance: consolidate workflows instead of wrapping every
  endpoint, return meaningful names, offer concise and detailed forms,
  paginate and filter by default [AnthropicTools].
* *Everything long returns a handle.*  `fuzz` and `model_check` return at
  once; the handle iterates, reports progress, and stops.
* *Debugger-style agent interfaces are precedent for the session part.*
  ChatDBG and debug-gym let a model drive an ordinary debugger
  [ChatDBG][debug-gym].  Existing debugger MCP servers split between one
  pass-through command tool (LLDB's built-in server) and a small curated
  verb set (the rr and Undo servers, about ten tools) [DebugMCP]; this
  design takes the second route.  What they lack, and this design adds, is control of
  nondeterminism: the scheduler and reads-from are the debugger's to choose.

---

## 3. Python API sketch and MCP mapping

### 3.1 Python

```python
import c11tester as c11

prog = c11.build(["queue.c", "harness.c"], flags=["-O1"])        # -> Program
prog = c11.Program("./harness", args=[])                          # or an existing instrumented binary

# ---- fuzzing ---------------------------------------------------------------
run = prog.fuzz(runs=2000, seed=1,
                policy=c11.random(),          # or c11.pct(depth=3)
                profile=1,                    # 0 bugs only, 1 conflicts, 2 + exact candidates
                outcome="r1,r2",              # optional, as in mcp-interface.md
                stop_on=None,                 # predicate, see 2.3
                budget=c11.Budget(seconds=60))
for ex in run: ...                            # ExecutionSummary: id, status, length, outcome, bugs
run.progress                                  # executions done, bugs, conflict keys, rate
run.bugs                                      # deduplicated, one shortest witness each
run.outcomes                                  # {outcome: (count, witness)}
cs = run.conflicts(rel=None, file=None, fn=None, var=None, top=10, since=None)   # -> [Conflict]

# ---- conflicts ---------------------------------------------------------------
c = cs[0]
c.rel, c.loc, c.a, c.b, c.via, c.rf, c.stats, c.why
c.witness                                     # Execution
c.resolve()                                   # exact sites and stacks of plain accesses (one replay)
print(c.brief())

# ---- reaching a state -------------------------------------------------------
s = prog.reach(c, before="both", watch=False)             # -> Session, via the witness
s.reached                                     # both_pending, per-access status, blocking event
s = prog.reach(c11.pair(c11.at("queue.c:40", op="store"),
                        c11.at("queue.c:88", op="load")),
               attempts=200, seed=1)                      # heuristic; may return ReachFailure
s = prog.start()                                           # paused at the first operation of main
s = prog.replay(token_or_execution, until="T0.2#14")       # paused before that event

# ---- a paused session -------------------------------------------------------
s.state()                                     # threads: status, pending op, site, short stack
s.candidates("T0.2")                          # writes the pending load may read, and why not the others
s.step("T0.2", rf="T0.1#9")                   # run one operation; rf optional
s.step("T0.1", n=3)
s.run_until(c11.pending(site="queue.c:88"),   # or c11.bug(), c11.events(100), c11.new_conflict(...)
            policy=c11.random(seed=3, only=["T0.2"], hold=["T0.1"]),
            max_events=10000)                 # -> StopReason
s.read("q.head")                              # memory, and per-thread readable values for atomics
s.token()                                     # checkpoint: replayable prefix
s.execution()                                 # the prefix so far, as an Execution

# ---- exhaustive checking ------------------------------------------------------
chk = prog.model_check(budget=...)                         # whole program
chk = s.model_check(stops={"T0.1": c11.returns("enqueue"),
                           "T0.2": c11.returns("dequeue")},
                    outcome="r1,r2",
                    query=c11.unordered(c.a, c.b),         # optional: find an execution where ...
                    budget=c11.Budget(executions=100000))
chk.wait()
chk.finished, chk.counts                      # complete / blocked / pruned / buggy / cut off
chk.bugs, chk.outcomes, chk.conflicts()       # same types as for fuzzing
chk.witness(query=True)                       # Execution or None

# ---- executions ----------------------------------------------------------------
ex.summary(); ex.threads(); ex.focus("q.head", "node.next"); ex.graph()
ex.explain("T0.2#14")                         # rf, why other writes were excluded, hb path
ex.token                                      # save, share, replay
```

Types: `Program`, `FuzzRun`, `Conflict`, `Session`, `CheckResult`,
`Execution` (with `ExecutionSummary` as its cheap form).  `Access`, `Loc`,
`Edge`, `Budget`, `StopReason`, `ReachFailure` are plain records.
Predicates and policies are small constructors, not a string language, which
sidesteps the open question in `mcp-interface.md` section 8 for the Python
side; the MCP side takes the same constructors as JSON objects.

The library also owns: the instrumented build (clang plus the CDSPass
plugin); the run directory (`.c11t/<run>/` with tokens, conflict tables and
logs); symbolization (program counters and addresses are sent raw with the
load bias; Python resolves them with the binary's DWARF and caches the
result, so `libmodel.so` gains no dependency and does no allocation-heavy
work inside the model); a watchdog that kills an execution that stops
yielding; and merging of tables from parallel fuzz workers.

### 3.2 Line protocol (runtime side)

Newline-delimited JSON, request/response with ids, plus unsolicited event
lines from a free-running job.  The whole command set:

| command | when | does |
|---|---|---|
| `hello` | any | versions, build id, options |
| `job` | idle | start fuzz, model check or replay: policy, seed, profile level, `stop_on`, budget, token and cut for replay, window stops |
| `state`, `cands`, `read` | paused | inspect |
| `step`, `until` | paused | advance; `until` takes predicate, policy, bound |
| `watch` | paused or idle | arm or clear watches on addresses or sites |
| `window` | paused | mark the prefix non-revisitable and start a model-check job from here |
| `conflicts`, `exec`, `token` | paused or between executions | query persistent tables; cursor and filter; one page per reply |
| `stop`, `quit` | any | end the job, end the process |

Events: `exec` (summary), `conflict` (new or reclassified key), `bug`,
`paused` (with the reason), `crash` (from the snapshot parent), `done`.

### 3.3 MCP tools

Each tool calls one library method and returns `brief()` text plus ids.

| MCP tool | library call | notes |
|---|---|---|
| `build` | `c11.build` | returns `program` id or compiler errors |
| `fuzz` | `Program.fuzz` | returns `job` id at once |
| `model_check` | `Program.model_check` / `Session.model_check` | `session` optional; with it, a window |
| `job` | `.progress`, `.wait(timeout)`, `.stop()` | status, bugs, outcomes; long-poll with a timeout well under the client's tool timeout; MCP progress and tasks are optional additions [MCP] |
| `conflicts` | `.conflicts(...)` | filter, `top`, `since` cursor; works on a fuzz or check job |
| `reach` | `Program.reach` | by conflict id or by a pair of specs; returns `session` id and what was reached, or the failure report |
| `start` | `Program.start` / `Program.replay` | from the beginning or from a token or execution id |
| `state` | `Session.state`, `.candidates`, `.read` | `thread=` adds candidates; `var=` adds memory |
| `step` | `Session.step` | `thread`, `n`, `rf` |
| `run_until` | `Session.run_until` | predicate and policy as JSON |
| `execution` | `Execution.*` | `view` = summary, threads, focus, graph, explain, token |

Eleven tools.  `checkpoint`/`restore`, `pause`/`resume`, `choose`,
`profile`, `minimize`, `classify`, `diff`, `recheck` from
`mcp-interface.md` are either absorbed (first five) or become library
functions exposed later as tools if agents without a shell need them.

---

## 4. Runtime changes required

In dependency order.  Each names the code it touches.  Items 1 to 4 are the
base; 5 to 8 are the conflict work; 9 to 11 are `reach` and windows.

1. **Recording configuration: one identity scheme and one token format in
   every mode.**  Factor the per-execution identity state out of
   `TrustDriver` (`rt2c`, `c2rt`, `nextIdx`, thread paths, `execAct`, the
   `TEvent` graph and `beginAction`/`endAction` bookkeeping in `trust.cc`)
   into a recorder that is active whenever a controller is attached.  Run
   controller-driven fuzzing with the `-g` runtime semantics: per-thread
   arenas, no writes-first `chosen_thread` heuristic (`model.cc`
   `getNextThread`), lazy SC, main waits for threads, locks as RMWs.  Cost:
   fuzzing in this configuration is slower than classic fuzzing (every read
   filters its candidates; one `TEvent` append per event) and long
   executions make long graphs (40 bytes per event in the shared heap,
   whose size is fixed).  Classic fuzzing stays for raw throughput, without
   tokens.  *This is the largest decision in the document; see open
   question 1.*

2. **Controller hook.**  A persistent `Controller` (`MEMALLOC`) consulted
   where `trust` is consulted today: `ModelChecker::get_next_thread`
   (thread choice), `ModelExecution::process_read` (rf choice, given the
   filtered candidates), `ModelChecker::finishRunExecution` (next job step).
   Policies inside the runtime: random with a seed derived from `(job seed,
   execution number)`, PCT, replay of a graph, exhaustive (the existing
   driver), interactive.  The time-dependent decisions in `fuzzer.cc`
   (`shouldWake`, `waitShouldFail`, `randomizeWaitTime`) become recorded
   decisions.

3. **Control channel.**  Socket descriptor from the `C11TESTER` options
   (`main.cc`, `params.h`); a JSON-lines reader and writer that does not
   allocate from the user heap; blocking read in the hook when paused,
   non-blocking check at execution end otherwise.  `snapshot.cc`
   `fork_loop`: inspect the `waitpid` status, emit a `crash` event with the
   recorded prefix, and continue with the next execution instead of exiting.

4. **Predicates and `until`.**  A small evaluator over the pending
   operations: site, kind, order, thread, location, occurrence count; bug;
   event count; new conflict key.  Used by `stop_on`, `until`, and window
   stops.  Site matching compares the `position` string (`action.h`) or a
   program counter for plain accesses.

5. **Sync log.**  Provenance of clock increases (2.1): `execution.cc`
   `read_from`, the acquire-fence merges in `process_read` and
   `process_fence`, `process_mutex`, `process_thread_action`;
   `clockvector.cc` gets a merge variant that reports which components
   rose.

6. **Conflict table.**  Persistent hash table keyed as in 2.5.  Fed from
   two places.  Atomic accesses: in `check_current_action`, after
   `add_action_to_lists`, pair the action with the last write and last read
   of every other thread on that location (`obj_thrd_map`,
   `obj_wr_thrd_map`; the loops in `r_modification_order` and
   `w_modification_order` already visit them), and for reads record each
   member of the candidate set from `build_may_read_from` with its fate.
   At profile level 1 in classic fuzzing the fate "excluded" is unknown for
   candidates that were not tried; level 2, and the recording
   configuration, filter all of them and record the reason, which requires
   `r_modification_order` to say which rule rejected a write (the same
   change `candidates` and `explain` need).  Plain accesses: item 7.

7. **Shadow memory.**  `datarace.cc`: in the read and write checks, when
   the previous access is by another thread and ordered, call the conflict
   table instead of doing nothing; pass `__builtin_return_address(0)` from
   `librace.cc` into the slow path.  Record atomic reads
   (`atomraceCheckRead`, `atomfullRaceCheckRead`) and keep read information
   across atomic writes until it has been checked.  Let every execution
   that hits a race record it as a conflict occurrence (today `raceset`
   suppresses all but the first across the whole run).  Take the backtrace
   when a key is created.

8. **Watches.**  A global armed flag plus a small address set checked in
   `cds_load*/cds_store*` and the memop checks: log mode (append thread,
   epoch, pc, kind, and the value read from memory) and yield mode (a new
   `action_type` that is a scheduling point only; excluded from event
   indices in the recorder and from the graph).  Needed by
   `Conflict.resolve`, `Execution.focus` on plain data, and
   `reach(watch=True)`.

9. **Replay to a cut.**  `TrustDriver::selectThread` restricted to a kept
   set (per-thread maximum index), then a hand-over to the controller
   instead of the extend phase.  The cut computation uses
   `computePorf`/`porfContains`.  Replay must match events by thread path,
   index, kind, order and site; the location check in `beginAction` stays
   as a warning.

10. **Windows** (`genmc-mode.md` phase 5): the reached prefix becomes a
    root frame whose events are non-revisitable; per-thread stops remove a
    thread from `next_P`.  Add the optional `query` (stop at the first
    execution satisfying a predicate, for example "b executed and not
    hb-after a").

11. **Cheaper context** (optional): shadow call stack via
    `cds_func_entry/exit` (`cmodelint.cc`; CDSPass already emits the calls
    for functions with atomics, and would need to emit them for all
    instrumented functions); allocation-site recording in the `-g` malloc
    hook for heap location names; a TSan-style per-thread access ring if
    resolve-by-replay is too slow.

Not runtime work: symbolization, token files, ranking, heuristic `reach`,
table merging, the MCP server.

---

## 5. Open questions for the user

1. **One configuration for agent-driven fuzzing?**  The design assumes
   fuzzing under a controller uses `-g` semantics and the TruSt graph as its
   record, so tokens move freely between fuzzing, sessions and windows.
   That gives up fuzzing speed and, until lazy SC is validated in fuzzing
   mode, means agent-driven fuzzing and classic fuzzing can disagree on
   SC-heavy programs.  The alternative is to keep classic fuzzing as is and
   translate its executions to tokens on a best-effort basis (heap
   addresses, SC order and lock handling can make the replay diverge).
   Which do you want?
2. **Scheduling points at plain accesses.**  Is the yielding watch (2.2)
   wanted, or is pausing at the enclosing visible operations enough?  The
   model checker does not need it; it exists only so an agent can step two
   plain accesses by hand.
3. **Naming heap and field locations.**  Allocation site plus offset is
   cheap.  Field names need the allocated type, which malloc does not give
   us.  Options: an annotation (`c11t_name(ptr, "node")`), inferring the
   type from the DWARF of the access site in Python, or offsets only.
4. **Site identity under inlining, macros and templates.**  Leaf location
   only, or leaf plus inlined-at chain?  The first merges all instantiations
   of a helper; the second splits keys by caller.  The proposal is leaf by
   default with an optional context depth.
5. **Default treatment of `ordered/thread` and `ordered/lock`.**  Counted
   only and one-line respectively is the proposal.  Is there a case where
   you want create/join-ordered pairs listed by default?
6. **Stale tokens after an edit.**  `recheck` by source-level matching is a
   heuristic (sites move, event indices shift).  Is "heuristic reach on the
   same site pair, plus the same window stops" an acceptable meaning for
   "re-run this counterexample on the patched program"?
7. **A `run_python` MCP tool?**  For agents with no shell, a tool that runs
   a script against the library would give them loops.  It is also an
   arbitrary code execution tool.  Leave it out unless you want it.
8. **Profile cost budget.**  Is a conflict profile that is on by default for
   agent-driven runs acceptable if it costs on the order of 10 to 20 percent
   (*estimate*), or should level 0 be the default?
9. **Mixed-size and partially overlapping accesses.**  Shadow memory is per
   byte; atomic actions are per object address.  A plain 1-byte store into
   the middle of an atomic 8-byte word is caught by shadow memory but has no
   candidate semantics.  Report as a conflict on the byte range and leave it
   there?

---

## 6. References

Tags: **[V]** checked against the source while writing; **[M]** from
memory of the paper, not re-read; treat the specific claim as unverified.

* [TSan-report] ThreadSanitizer report format: both accesses with stacks,
  mutexes held, "Location is heap block of size N allocated by thread T",
  thread creation stacks. [V]
  https://github.com/google/sanitizers/wiki/ThreadSanitizerReportFormat
* [TSan-flags] `history_size`, `suppress_equal_stacks`, `halt_on_error`.
  [V]  https://github.com/google/sanitizers/wiki/ThreadSanitizerFlags and
  `compiler-rt/lib/tsan/rtl/tsan_flags.inc`.  Shadow cells (N words per 8
  bytes, reads stored, random eviction): [V]
  https://github.com/google/sanitizers/wiki/ThreadSanitizerAlgorithm.
  Programmatic access to a report (`__tsan_get_current_report`,
  `__tsan_get_report_data`, `__tsan_get_report_mop`, `__tsan_get_report_loc`,
  `__tsan_get_report_thread`): [V] `compiler-rt/lib/tsan/rtl/tsan_debugging.cpp`.
  Its shape (a report is a record of memory operations, locations, mutexes
  and threads, each with a trace) is the model for `Conflict`.
* [FastTrack] Flanagan, Freund.  FastTrack: efficient and precise dynamic
  race detection.  PLDI 2009. [M]
* [rr] O'Callahan et al.  Engineering record and replay for deployability.
  USENIX ATC 2017.  https://rr-project.org [M]
* [Pernosco] https://pernos.co/about/overview/ [M]
* [CHESS] Musuvathi et al.  Finding and reproducing Heisenbugs in concurrent
  programs.  OSDI 2008. [M]
* [GenMC] Kokologiannakis, Vafeiadis.  GenMC: a model checker for weak
  memory models.  CAV 2021.  CLI and API: [V]
  https://github.com/MPI-SWS/genmc/tree/master/doc/manual.  TruSt:
  Kokologiannakis, Marmanis, Gladstein, Vafeiadis.  Truly stateless, optimal
  dynamic partial order reduction.  POPL 2022. [M]
* [Coyote] CLI (`--strategy`, `--seed`, `coyote replay`, `--json-report`,
  coverage outputs): [V]
  https://microsoft.github.io/coyote/get-started/using-coyote/
* [Nekara] Mudduluru et al.  Nekara: generalized concurrency testing.  ASE
  2021.  The API names are [M].
* [PCT] Burckhardt, Kothari, Musuvathi, Nagarakatte.  A randomized scheduler
  with probabilistic guarantees of finding bugs.  ASPLOS 2010. [M]
* [PCTWM] Gao, Chakraborty, Kulahcioglu Ozkan.  Probabilistic concurrency
  testing for weak memory programs.  ASPLOS 2023 (built on C11Tester; depth
  counted in communication relations).  [V] from abstracts only.
  https://doi.org/10.1145/3575693.3575729
* [RFF] Wolff, Shi, Duck, Mathur, Roychoudhury.  Greybox fuzzing for
  concurrency testing.  ASPLOS 2024.  Abstract schedules are positive and
  negative reads-from constraints; an infeasible constraint degrades to the
  baseline scheduler instead of failing. [V]
  https://www.comp.nus.edu.sg/~gregory/papers/asplos24.pdf
* [RaceFuzzer] Sen.  Race directed random testing of concurrent programs.
  PLDI 2008. [M]
* [Maple] Yu, Narayanasamy, Pereira, Pokam.  Maple: a coverage-driven testing
  tool for multithreaded programs.  OOPSLA 2012. [M]
* [Razzer] Jeong et al.  Razzer: finding kernel race bugs through fuzzing.
  IEEE S&P 2019. [M]
* [Snowboard] Gong et al.  Snowboard: finding kernel concurrency bugs
  through systematic inter-thread communication analysis.  SOSP 2021. [M]
* [Krace] Xu et al.  Krace: data race fuzzing for kernel file systems.  IEEE
  S&P 2020. [M]
* [CP] Smaragdakis et al.  Sound predictive race detection in polynomial
  time.  POPL 2012. [M]
* [WCP] Kini, Mathur, Viswanathan.  Dynamic race prediction in linear time.
  PLDI 2017. [M]
* [DC] Roemer, Genc, Bond.  High-coverage, unbounded sound predictive race
  detection.  PLDI 2018. [M]
* [CCI] Jin et al.  Instrumentation and sampling strategies for cooperative
  concurrency bug isolation.  OOPSLA 2010. [M]
* [Falcon] Park, Vuduc, Harrold.  Falcon: fault localization in concurrent
  programs.  ICSE 2010. [M]
* [AnthropicTools] Writing effective tools for agents. [V]
  https://www.anthropic.com/engineering/writing-tools-for-agents
* [AnthropicCode] Code execution with MCP. [V]
  https://www.anthropic.com/engineering/code-execution-with-mcp
* [ChatDBG] Levin et al.  ChatDBG: an AI-powered debugging assistant. [V]
  abstract.  https://arxiv.org/abs/2403.16354
* [debug-gym] https://arxiv.org/abs/2503.21557 [V] abstract.
* [DebugMCP] LLDB MCP server: https://lldb.llvm.org/use/mcp.html ; rr:
  https://pypi.org/project/rr-mcp/ ; Undo:
  https://docs.undo.io/java/MCPServer.html  ([V] from listings, not from
  the repositories.)
* [MCP] Progress: https://modelcontextprotocol.io/specification/2025-11-25/basic/utilities/progress ;
  tasks extension: https://modelcontextprotocol.io/seps/2663-tasks-extension ;
  2026-07-28 changes: https://modelcontextprotocol.io/specification/2026-07-28/changelog [V]
* C11Tester: Luo, Demsky.  C11Tester: a race detector for C/C++ atomics.
  ASPLOS 2021.
