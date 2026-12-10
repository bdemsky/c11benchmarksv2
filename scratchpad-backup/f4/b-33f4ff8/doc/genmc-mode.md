# GenMC-style exhaustive exploration in C11Tester ("TruSt mode")

Status: design rev 2 (2026-12-08), after review; phase 1 implemented (trust.cc),
phase 3 in progress (sccheck.cc).  Author: Claude, with Brian Demsky.
Section 11 records the review's findings and how each was resolved; where it
disagrees with earlier sections, section 11 wins.

## 1. Goal

Add an exploration mode to C11Tester that enumerates every consistent execution
of a (bounded, deterministic) program exactly once, using the TruSt algorithm
that underlies GenMC [Kokologiannakis et al., POPL'22], while keeping
C11Tester's existing random-fuzzing mode.  Both modes must share **one memory
model**; they may use different implementation strategies with different costs
(fuzzing: cheap per-execution, no history; model checking: exhaustive, keeps an
exploration stack).

Selected with `C11TESTER="-g ..."` (flag name provisional).

Non-goals for the first version: snapshot-based prefix reuse (we replay from
scratch, like GenMC), condition variables, the MCP "window" interface (designed
for in §9 but built later).

## 2. Background: TruSt in one page

Executions are graphs: events `⟨tid, idx, label⟩`, an insertion order `≤G`
("stamps"), and `rf` (each read → the write it reads).  `porf = (po ∪ rf)+`.

```
Visit(G):
  if !consistent(G) return
  a := next_P(G)                       -- deterministic, respects po,
                                       -- RMW read/write adjacent
  ⊥     : complete execution
  error : report
  read  : for w in W_loc(a): Visit(G[rf(a) := w])          -- forward revisits
  write : Visit(G)                                          -- (rf-equivalence: no co choice)
          for r in R_loc(a) with ¬(r porf a):              -- backward revisits
             D := {e | r <G e ∧ ¬(e porf a)}               -- note: a ∈ D
             if ∀e ∈ D ∪ {r}: MaximallyAdded(G, e, a):
                 Visit((G \ D) ∪ {a}[rf(r) := a])          -- keep a, its porf prefix
  other : Visit(G)
```

`Previous(e, a) = {e' | e' ≤G e ∨ e' porf a}`.  `e` is *maximally added
before `a`* iff (i) no read in `Previous(e,a)` reads from `e`, and (ii) `e` is
co-maximal in `Previous(e,a)` (a write), or reads from the co-maximal write
there (a read).  This "maximal extension" condition makes each backward revisit
happen from exactly one graph: no revisit sets, linear memory, optimal.

We use the **reads-from equivalence** variant (TruSt §4.2, Algorithm 2): `co` is
not enumerated; it is a partial order of constraints, and the co used for
maximality is `GetConsCO(G \ D) ++ [D ∩ W in ≤G order]`.  Concretely, for a
backward revisit of `r` by `a`:

* every deleted write `e` must not be read by any read with a smaller stamp
  (it must not itself have backward-revisited anything);
* every deleted read `e` on location `x` must read from the latest-stamped
  deleted write to `x` with stamp `< stamp(e)` if one exists, otherwise from
  `maxKept(x)`;
* `r` must read from `maxKept(loc(r))`;

where `maxKept(x)` is the write to `x` that a deterministic, consistent
linearization of the kept graph's coherence constraints places last (§5.2).

TruSt's proofs need: consistency independent of `≤G`, porf-acyclicity,
prefix-closedness, maximal extensibility, and a deterministic, *exact*
`GetConsCO`.  §4 explains how C11Tester's model meets these.

## 3. Architecture

### 3.1 What survives rollback

C11Tester runs every execution in a forked child of the snapshot point.
`ModelChecker` and everything `MEMALLOC`/`model_malloc` lives in the shared
mmap (`sStaticSpace`) and persists; `ModelExecution`, actions, threads, the
user heap and globals are restored on every rollback.

New persistent component: **`TrustDriver`** (`trust.{h,cc}`, `MEMALLOC`), owned
by `ModelChecker`.  It holds the exploration state:

```
struct TEvent {             // one graph event, persistent
  uint32 ctid, idx;         // canonical thread id, index in thread
  uint32 stamp;             // insertion order
  uint8  kind;              // READ, WRITE, RMW_R, RMW_W, NA_WRITE, FENCE,
                            // CREATE, START, JOIN, FINISH, LOCK..., ASSUME, BLOCK
  uint8  mo;                // memory order
  uintptr_t loc;            // address in the execution that recorded it
  int32  rf;                // event index of the write read (reads), else -1
  uint64 value;             // value written / read (for diagnostics, CAS)
  bool   revisitable;       // false for events in the porf-prefix of a
                            // write that performed a backward revisit
};
struct Frame { ModelVector<TEvent> graph; ModelVector<WorkItem> work; };
ModelVector<Frame> stack;    // one frame per active backward revisit
```

`WorkItem` is either `ReadAlt{read, write}` (forward revisit: change rf) or
`BackRevisit{read, write}`; both carry the stamp at which they were generated.

### 3.2 One execution = replay + extend

1. **Replay.**  Re-run the program from the snapshot, forcing every scheduling
   decision and rf choice to reproduce the top frame's graph.  The scheduler
   picks, among threads whose next pending action corresponds to an unexecuted
   graph event, the one with the smallest stamp whose rf source has already
   executed.  porf-acyclicity guarantees progress; because hb ⊆ porf, all
   clock vectors, release sequences and non-atomic memory contents come out
   right.  Each pending action is checked against the recorded event
   (kind, order, location); a mismatch is reported as program nondeterminism.
2. **Extend.**  Once every graph event is executed, add events with `next_P` =
   lowest canonical thread id with an enabled pending action (LTR order; an
   RMW write always immediately follows its read).  Each new event gets the
   next stamp and is appended to the graph:
   * read: compute the consistent rf candidates (§5.1); take the default
     (§5.3); push a `ReadAlt` for each other candidate;
   * write: compute backward-revisit candidates (same location, not porf-before
     the write), newest stamp first; push a `BackRevisit` for each that passes
     the maximality test, stopping at the first that fails (if a newer
     candidate fails, every older one fails too, since its deleted set is a
     superset);
   * RMW: the read part is a read (it *may* pick a write already read by
     another RMW, see §4.4); the write part is a write.
3. **End of execution** (complete, blocked, inconsistent, or buggy): pop the
   next work item.  `ReadAlt`: cut the top graph to the read's stamp, set rf.
   `BackRevisit`: cut the top graph to the write's stamp, push a new frame
   containing the events with stamp `≤ stamp(r)` plus the porf-prefix of the
   write, set `rf(r) := write`, mark the write's porf-prefix non-revisitable.
   An empty work list pops the frame.  An empty stack ends exploration.

Consistency of a revisited graph is checked when it is replayed (the forced
rf goes through the normal feasibility check); an infeasible replay is counted
as a pruned execution and abandoned (GenMC does the same in `isRevisitValid`).

### 3.3 Identities that must be stable across executions

* **Threads.**  C11Tester allocates thread ids sequentially in physical
  creation order, which a backward revisit can change.  The graph uses
  canonical ids: a created thread's id is recorded in its CREATE event; on
  replay the driver keeps a per-execution canonical↔runtime map.  New threads
  get fresh canonical ids.  Each event's porf view is an array indexed by canonical id; its stride
  starts at 64 and doubles when a thread with a larger id is created
  (`growThreads`), so the number of threads per execution is not bounded
  (it used to abort at 62, even for threads joined one at a time).  Ids
  are not recycled within an execution after a join: a recycled id's
  view entry would have to stand for two threads, which is sound only if
  the joined thread's events are porf-before every event of its successor,
  and threadCmp, the graph hash and the replay maps all assume one thread
  per id.  The cost is memory: events x stride ints per execution.
* **Events.**  `(ctid, idx)` where `idx` counts the thread's visible actions.
* **Non-atomic writes.**  C11Tester lazily turns the latest non-atomic store to
  a location into a `NONATOMIC_WRITE` action when an atomic access needs it.
  Its identity is `(ctid, k, loc)` with `k` the index of the storing thread's
  last visible event before the store.  These writes are rf targets but never
  initiate backward revisits (an atomic read that could observe a non-atomic
  write without hb is a data race, which is reported as a bug).
* **Addresses.**  Today user `malloc` is glibc's allocator, so heap addresses
  depend on the physical interleaving, which a backward revisit changes.  In
  TruSt mode C11Tester intercepts `malloc`, `calloc`, `realloc`,
  `posix_memalign`/`aligned_alloc` and `free`, and serves each canonical
  thread from its own arena (a dlmalloc `mspace` carved out of user memory, so
  the fork snapshot restores it).  An address then depends only on the
  allocating thread's own sequence of allocations, which is determined by
  that thread's reads.  `free` returns the chunk to its owning arena, found
  from a per-arena address range.  A cross-thread free can still change a
  later allocation's address in the owning arena; we accept this and detect
  it, since every replayed event's location is checked against the recorded
  one.  The driver identifies events by `(ctid, idx)`, never by address.
  Allocations made before the model starts stay with glibc.

## 4. Memory model (shared by both modes)

### 4.1 Base

RC11 [Lahav et al. PLDI'17] with **C++20 release sequences** (a release write
or a write po-after a release fence, extended only through rf;rmw chains);
consume = acquire; porf-acyclic (C11Tester never reads from an unexecuted
write).  GenMC v0.20's generated RC11 checker computes the same release
sequences, so execution counts are directly comparable.

### 4.2 Coherence

Coherence (CoWW/CoWR/CoRW/CoRR) and RMW atomicity are already enforced by
C11Tester's `mo_graph` constraint graph, built from hb.  This is exactly a
writes-before-style partial co, which is what the rf-equivalence variant
needs.  Without SC, an acyclic constraint graph always extends to a consistent
total co, and any constraint-maximal write can be placed last; so reading from
it is consistent (maximal extensibility).

### 4.3 Sequential consistency: lazy SC

Today C11Tester fixes the SC order S to the execution order
(`obj_last_sc_map`, `get_last_seq_cst_fence`, the 29.3 checks).  That breaks
TruSt's requirement that consistency not depend on insertion order, and it is
C11 rather than RC11.

Plan: replace it, in **both** modes, by RC11's psc acyclicity checked lazily:
maintain psc edges among SC events in an incremental constraint graph that
also contains the mo constraints, and reject a choice that creates a cycle.
Because co is only partial, psc acyclicity of the partial graph is necessary
but not sufficient (deciding SC consistency for an rf-only graph is
NP-complete).  The check is made exact by:

1. **propagation**: for every pair of mo-unordered writes on the same location
   relevant to SC, test both orientations; if both close a cycle the graph is
   inconsistent, if exactly one does, add the other orientation; iterate to a
   fixpoint;
2. **search**: if open pairs remain, search their orientations (exponential
   only in the open pairs; expected rare).

The same procedure, with a canonical tie-break (orient by stamp, backtrack
only when forced), is `GetConsCO` for maximality.  Lazy SC is phase 3 (§8);
until then TruSt mode handles programs whose SC accesses can be treated as
acq/rel only behind an explicit `-g-unsafe-sc` flag, and otherwise refuses
programs with SC accesses or fences.

### 4.4 RMW atomicity in exploration

TruSt explores an RMW read that picks a write already read by another RMW: the
graph is consistent until the RMW's write part is added, at which point it is
inconsistent, but that write part's backward revisits (e.g., making the *other*
RMW read from it) are how the opposite RMW order is found.  So in this mode
`build_may_read_from` must not filter "second RMW" candidates; the write part
computes its backward revisits and then the execution is abandoned as
inconsistent.

### 4.5 Spin loops and blocking

GenMC's approach: loops whose iterations have no side effects are rewritten
so that one iteration runs and then `assume(exit-condition)` blocks the thread
if it would loop again.  A blocked read stays in the graph and can be
backward-revisited by a later write, which unblocks it.  Phase 1 provides
`cds_assume(cond)` in the runtime; phase 4 adds automatic detection to
CDSPass.  An execution ending with blocked threads is counted as *blocked*;
it is a deadlock bug only if every blocked thread's blocking read reads the
mo-maximal write.  Precisely (`ModelExecution::blocked_is_deadlock`): the
reads that decided the block are the thread's accesses since its block
region began (the blocking call, the spin-loop iteration, or a timed-wait
retry loop, see below).  An access superseded by the thread's own later
write to the location is skipped (a condition variable's word, rewritten
by the next wait); each other read, and the thread's last write to each
location, must read (or, for an RMW or a write, be) a write that is last
in some linearization of mo: no write to the location is known to be
mo-after it, and all blocked threads see the same write there.  Two unordered writes can each be last (review round 2, finding 12;
requiring the write to be mo-after every other one missed GenMC's liveness
violation on such programs).  This uses the coherence order mo_graph
holds; an SC order could force more edges, which the check ignores (an
approximation for programs whose blocked reads have SC writes that are
unordered in mo_graph).

**Implemented (CDSPass + runtime).**  A loop is a spin loop when its body
contains only loads, side-effect-free instructions and atomic writes, and
every header phi takes, through other phis, only loads of one location (same
ordering) or, if the loop has CASes, the old value / success flag of such a
CAS (GenMC's `areBlockPHIsRelatedToLoopCASs`).  The entry value matters too:
`r = x + 1; while (!CAS(&x, &r, 42));` is not a spin loop, since blocking a
failed first iteration would lose the run where the second CAS succeeds.
The pass calls `cds_spin_start()` at the header and `cds_spin_block()` on
every backedge; in `-g` mode the runtime blocks (assume false) when the
thread made no atomic write since the header.  This dynamic check replaces
GenMC's static "failed CASes lead to the header" proof.

Load annotation (GenMC's SAVer filter): when the loop has no atomic writes
and its only exit is the latch branch `icmp pred (atomic load), const`, the
load is preceded by `cds_spin_annot(pred, c, bits)`.  For that read, an
alternative rf whose value fails the exit condition is pushed only if no
other candidate is mo-after it (GenMC keeps the co-maximal store); the default
choice is always kept.  Without it, `while (x != 0)` against a writer of 42
values explores about 43² executions per reader.

Loop shapes.  Clang `-O1` rotates loops: the first exit check is peeled
before the loop, so a spinning thread could fail it once more before its
first blocking backedge (sound, but more executions than GenMC, e.g. 36 vs 24
on data-structures/fcombiner-async).  GenMC's pipeline (inlining, SROA,
CFG simplification, jump threading) never rotates, so the CDSPass plugin
sets `-rotation-max-header-size=0` unless the user set it.  Loops then reach
the spin analysis in GenMC's shape after the rest of `-O1`.
`llvm.assume`, `llvm.expect` and noalias scope declarations count as
side-effect free (clang turns `if (full) return NULL;` with a dereferenced
result into an `llvm.assume`).  Remaining differences: GenMC reports 1 for
saver/spin-load where we report 3 (its count drops runs in which the first
read misses and a later iteration exits); we apply spin-assume to
saver/spin-cas5/8, where GenMC does not, and report 2 for its 3.

Dynamic side-effect check, as GenMC: a fetch-and-op write that stores the
value it read (GenMC: an exchange) is not an effect, so a failed
test-and-set (`xchg` reading 1, writing 1) can block (data-structures/
ttaslock).  CAS writes always count.

Zero-net-effect loops (GenMC's ZNE), checked per latch on the blocks that
lead from the header to it:

* *Lock ZNE*: the path locks a mutex, only reads, and unlocks it (header has
  no phis).  `cds_zne_lock()` before the unlock blocks the thread (if the
  unlock is shared with an exit path, the call goes on the backedge).
* *FAI ZNE*: the path does a fetch-and-add and then its inverse (same
  location, cancelling constants), with no other effect except CASes before
  the inverse, and no loop exit after it.  `cds_zne_fai(ptr)` before the
  inverse makes the thread wait (`ZNE_WAIT` action, re-checked at every
  scheduling step) while GenMC's condition holds: no non-FAI write by the
  thread since the iteration began or since its last FAI, the last FAI was
  on `ptr`, and every access to that location other than FAIs happens before
  that FAI.  A later access that breaks this lets it continue.  A rotated
  shape (inverse first in the header, the first FAI peeled before the loop)
  is also recognized.  As in GenMC, once some non-FAI reader is concurrent
  with the counter the loop never qualifies again, which is why
  saver/spin-fai-fail needs GenMC's `-unroll=1`.
  In a replay the wait passes wherever the recorded execution passed,
  without re-checking.  After a backward revisit the access that let it
  pass may be gone (the wait is kept as part of the revisiting write's
  porf-prefix, the other thread's access is not): the thread then passes a
  wait it would have stayed in.  This is sound, since `ZNE_WAIT` is a
  reduction, not program semantics (the program has no wait there), and
  it loses nothing; at worst it re-explores a graph also reached with the
  wait honoured, which the graph hash reports as a DUPLICATE execution.
  Not reproduced (review round 2); re-checking would have to block a
  thread whose later events the forced graph already contains.

Mutexes become RMWs on a lock word (`lock` = acquire CAS 0→1 that blocks via
assume on failure, `trylock` = CAS that may fail, `unlock` = release store 0),
so lock orders are explored through rf like any other RMW.

Barriers and read-write locks follow GenMC's runtime headers (with its BAM
optimization off, as the comparison runs it).  `pthread_barrier_wait` reads
the size, does an acq_rel fetch-and-add on the arrival count and an acquire
load that must see the end of its round (else, in `-g` mode, the thread
blocks; in fuzzing mode it waits on the word, see below).  A `pthread_rwlock_t` holds
12 lock words (bytes 0..47; glibc's `__flags`, which the `_NP` initializers
set, is left alone): word i (1..11) belongs to the thread with canonical id i
(stable across replays), word 0 is shared by all other threads as a reader
count.  A reader takes its own word (a word counts its owner's nested read
locks), a writer every word in order.  Unlock is a release RMW of the
thread's own word, whose value tells whether it releases a read or the
write lock (pthread.cc).  A writer marks the first word HELD once it
holds the lock (WAITING+i while it waits for the readers of word i), and an
unlocking writer clears the mark before it frees any word, so try-locks
fail only on a held lock (POSIX), not on another writer's transient words.
In fuzzing mode a thread that must wait for a barrier, rwlock or
pthread_once word waits on it as on a futex (and the writes that can end
the wait wake it), so a deadlock blocks every thread and is reported.
There every write of an rwlock word is an RMW (stores are exchanges), so
the writes are totally ordered and an RMW reads the latest value.

Semaphore operations are seq_cst (POSIX semaphores synchronize memory;
fuzzing runs them under a model mutex), and trywait failures follow the
rule for repeated timeouts below.  A futex has a wake word as well as its own word: a wait reads
the wake word, checks the futex word, and then blocks unless a later wake
(an exchange of a fresh value into the wake word) is seen, so a wait that misses
its wake is reported as a deadlock (lost wakeup).  Both sides start with a
seq_cst fence, the kernel's barriers.

Condition variables are one word with glibc-style waiter groups, so that a
signal wakes at most one waiter that was waiting when it was sent
(conditionvariable.cc).

Timed waits.  `-g` has no clock: a timed wait (condition variable,
semaphore, futex, timed locks, tryjoin/timedjoin, poll/select/epoll) can
always time out, and the read that decides it explores both outcomes.
Sleep, yield (`sleep`, `usleep`, `nanosleep`, `clock_nanosleep`,
`sched_yield`, `thrd_yield`) and poll/select with no descriptor are timed
waits that always time out.  A retry loop around such a wait would run to
the event bound, so (`TrustDriver::timeoutCheck`, review round 2, findings
1, 2, 4):

* *Repeats.*  A timeout repeats the thread's previous one if it is at the
  same call site (the return address of the program's call, plus the
  waited-on object) and the thread made no atomic write with an effect
  since that one (writes inside the wait itself, like relocking the mutex,
  do not count, nor does an RMW that writes the value it read, like the
  waiter-bit fetch_or libstdc++'s timed futex waits repeat).
  A thread may time out `-T NUM` times in a row (default 2); the next
  repeat blocks (assume), as GenMC does for a side-effect-free spin loop,
  until a write revisits one of the loop's reads.  Local state is
  invisible to the runtime, so a loop that gives up after more than `-T`
  timeouts is cut short: the deadlock report says so, and `-T` raises the
  bound.  Using the call site rather than only the object keeps two
  different calls in a row (or two `select`s, whose only object was a
  stack slot) apart.
* *Region.*  The deadlock check (above) examines the whole retry loop,
  from the start of the first wait of the run of timeouts, not only the
  last wait: a stale read of the loop's stop flag, or of the mutex it
  relocks, means the loop is not stuck.
* *Loops that read nothing.*  If the thread made no atomic read since the
  run of timeouts began (e.g. `for (i = 0; i < 10; i++) sleep(1);`, or
  poll on a pipe, which is not model memory), no write can change what the
  loop sees, so blocking would only lose its continuation: it keeps timing
  out, up to the per-thread event bound (`-b`), where it is cut off.
* `poll` with descriptors does not block after `-T` timeouts but waits on
  (sleeps again until a descriptor is ready, see epoll.cc), since another
  thread's write to a pipe is not an event the graph can revisit with.

A polling loop such as `while (!atomic_load(&f)) usleep(1);` thus ends
after `-T` iterations that saw nothing new, exactly as a spin loop does
under spin-assume, and the store to `f` revisits its reads.  The GenMC
corpus has no timed waits, so none of this changes its results.

Clocks.  The program's `clock_gettime`, `gettimeofday` and `time` are
virtual in both modes, and the runtime's deadlines and sleeps use the same
time (`model_now_ns`).

* `-g` (`TrustDriver::virtualTime`): the time a thread sees is 1 ms per
  event in the porf-prefix of its last event, plus 1 us per call since,
  offset from the real clocks when exploration began.  It depends only on
  the graph, so replays agree (with the real clock, a program whose
  accesses depend on the time, such as libstdc++'s timed semaphore waits,
  replayed differently and lost executions); each thread's clock strictly
  increases.  A thread that times out or sleeps sees at least the deadline
  afterwards (`timePasses`), so a 20 ms back-off that times out has lasted
  20 ms.  This floor is per thread: another thread that synchronizes with
  it afterwards may see an earlier time (and after more than 1000 calls
  without an event, porf monotonicity is lost too).  -g still makes no
  timing assumptions: a timed wait may time out whenever it could at all,
  e.g. a 30 s wait before another thread's 50 ms one.
* Fuzzing (`ModelExecution::vclock`): one clock per execution, starting
  at the real time when the execution began.  It advances 1 us per model
  action and per clock read; a sleeping or timed-waiting thread wakes only
  once it reaches its deadline; when every thread is blocked or asleep it
  jumps to the earliest deadline (`Scheduler::select_next_thread`).  A
  thread retrying a timed lock or join sleeps part of the time left
  (`model_retry_pause`) rather than yielding, so time can jump.  Before,
  fuzzing used the real clock, woke a random sleeper when all threads were
  blocked and shortened timed-wait deadlines at random: timed waits
  expired early (a 30 s wait before a 50 ms one, gRPC's 10 s
  `gpr_event_wait` after 150 ms) and sleeps took no program time.

Pipes and eventfds made by model threads each get a channel word at a
fixed address (pipe.cc): the bytes in the pipe or the eventfd count, plus
an EOF bit.  `write` and `read` are acq_rel RMWs of the word with the real
system call between the RMW's read and write parts, so the kernel sees
them in the word's (total) modification order and replays reproduce the
data; the last close of a pipe's write end sets the EOF bit.  poll, ppoll,
select and pselect answer readability of such descriptors with an acquire
load of the word, not from the kernel, so the answer is an event of the
graph and a ready answer synchronizes with the write (GLib's and Qt's
event-loop wakeups need that edge, in both modes).  A blocking read or a
poll that waits only on such descriptors blocks in `-g` when they are not
ready (a deadlock if the loads see the latest writes), and a finite
timeout follows the timeout rule above.  In fuzzing such a wait waits as
on a futex (a channel-change counter that every write, close and escape
wakes), so a wait nothing can end is reported as a deadlock.  A poll or
select set that mixes modelled and other descriptors takes the kernel's
answer for all of them in `-g` (loading every word in every probe of the
waiting loop blew exploration up).  Before its real read a read asks the
kernel (zero-timeout poll): if the model says data but the kernel has
none, another reader took it first, and `-g` cuts the execution (the
word's order differs from the order the reads ran in; the real read would
block the whole process), fuzzing takes the channel out of the model.
writev is modelled; readv, dprintf, fdopen, splice, tee, vmsplice,
sendfile and copy_file_range take the channel out of the model (the
kernel decides; reads and writes stay acq_rel RMWs, so they still
synchronize); fcntl(F_DUPFD) shares the channel; close_range and
closefrom close it.  epoll_wait on a list (kept from epoll_ctl) of only
modelled read ends, level-triggered and for input, is a poll of them;
other lists ask the kernel.

## 5. Driver algorithms

### 5.1 rf candidates for a new read

All writes to the location currently executed (C11Tester's
`obj_wr_thrd_map`), plus the non-atomic write conversion, filtered with
`r_modification_order` in check-only mode (and lazy SC).  Under prefix-closed,
order-independent consistency, the feasibility of "`r` reads `w`" depends only
on the current graph, so infeasible alternatives are never pushed.

### 5.2 `maxKept(x)` for a candidate revisit

Kept set `K = {e | stamp(e) ≤ stamp(r)} ∪ porfprefix(a)`; `K` is porf-closed
whenever the revisit can pass the maximality test.  Build the coherence
constraint graph on the writes to `x` in `K` using only events in `K` (edges
induced by deleted events must be excluded, so C11Tester's `mo_graph` cannot be
used directly):

* `w1 hb w2 ⇒ w1 → w2`; `w1 hb r ∧ rf(r)=w2≠w1 ⇒ w1 → w2`;
  `r hb w2 ∧ rf(r)=w1≠w2 ⇒ w1 → w2`;
  `r1 hb r2 ∧ rf(r1)=w1≠rf(r2)=w2 ⇒ w1 → w2`;
* RMW `u` reading `w`: `w → u`, and `u → w'` for every other successor `w'`
  of `w` (to a fixpoint);
* (phase 3) SC constraints.

hb of kept events is available from the live clock vectors (hb ⊆ porf and `K`
is porf-closed, so their clocks do not depend on deleted events).
`maxKept(x)` = the sink with the largest stamp.  Cost is quadratic in the kept
accesses to `x`; it is computed only for `loc(r)` and the locations of deleted
reads, and memoized per candidate.

### 5.3 Default rf for a new read

Any consistent choice works for completeness, since all candidates are pushed.
We take the write C11Tester's constraint graph places last that has the largest
stamp, which keeps the
default consistent with the maximality definition and tends to make
backward revisits pass the test.

### 5.4 Bugs

An error event (assertion, data race, uninitialized load, deadlock) ends the
execution.  Default: stop exploration at the first bug and print the trace
(GenMC's behaviour); `-g-all` keeps exploring and counts buggy executions.

## 6. Integration points in C11Tester

* `ModelChecker::handleChosenThread` / `getNextThread`: in TruSt mode, thread
  selection is delegated to the driver (replay order, then LTR); the
  writes-first `chosen_thread` heuristic is disabled except for RMW
  continuation.
* `ModelExecution::process_read`: rf comes from the driver (forced in replay,
  default in extend); candidates from §5.1.
* `ModelExecution::check_current_action`: notify the driver of every executed
  action (event mapping, write → revisit computation).
* `ModelChecker::finish_execution`: ask the driver for the next work item;
  stop when the stack is empty instead of at `-x`.
* `Fuzzer` keeps its role for fuzzing mode; a `TrustFuzzer` subclass holds the
  hooks so most changes stay out of the core.
* Output: executions explored, complete, blocked, pruned (inconsistent
  replays), buggy; `-v` prints each complete graph.

## 7. Validation against GenMC

GenMC v0.20 (cloned at `../ref/genmc`) is the oracle.

1. Build GenMC against the installed LLVM.
2. Test corpus: GenMC's `tests/correct` and `tests/wrong` programs (they come
   with expected execution counts), classic litmus tests (SB, MP, LB, IRIW,
   WRC, 2+2W, CoRR…, with every mix of orders), the CDSChecker benchmarks, and
   generated litmus tests.  Each test is compiled for both tools with a small
   shim header mapping GenMC's API (`__VERIFIER_*`) to C11Tester.
3. Compare: number of complete executions and blocked executions, and the
   **set of outcomes** (final values of designated variables, observed via
   per-execution output).  GenMC's counts are with `--disable-…`/default
   options that match rf-equivalence (no co enumeration): GenMC v0.20 tracks
   co, so compare *outcome sets* and *rf-equivalence classes*; exact count
   comparison uses GenMC's execution dump collapsed to rf-classes.
4. On mismatch: dump both tools' executions (GenMC `--print-exec-graphs`,
   ours `-v`), diff the rf-classes, and minimize the test.
5. Also cross-check internally: TruSt mode must find exactly the outcomes that
   long fuzzing runs find (fuzzing ⊆ TruSt), and never produce a duplicate
   rf-class (checked by hashing each complete graph).

## 8. Phases

1. Driver skeleton, replay, extend, forward + backward revisits, maximality,
   for relaxed/acq/rel atomics, RMWs, fences (non-SC), thread create/join,
   `cds_assume`, per-thread allocation arenas.  Validate against GenMC on
   non-SC tests.
2. Test harness and corpus; GenMC comparison scripts.
3. Lazy SC (both modes), exact `GetConsCO`.  Validate SC-heavy tests.
4. Mutexes as RMWs, automatic spin-loop rewriting in CDSPass.
5. Window mode for the MCP interface (§9).

## 9. Forward compatibility: windowed checking

The MCP interface will let a client drive a program (random, paused or guided
threads), set a start point and per-thread stop points, and model-check only
the window.  In TruSt terms: the prefix is a graph whose events are all
non-revisitable (the same flag used for revisiting writes' prefixes); events
added in the window are explored normally; a thread reaching its stop point
becomes unavailable to `next_P`, and an execution where all threads are
finished or stopped is complete.  Prefix writes remain rf candidates for
window reads, so weak behaviours across the cut are kept.

## 10. Open risks

* Exactness and cost of lazy SC (§4.3), the main research risk.
* Address stability: per-thread arenas (§3.3) cover the common cases;
  cross-thread frees and allocation inside uninstrumented libraries remain.
* C11Tester code paths that assume execution order is meaningful beyond hb
  (seq numbers used in `<` comparisons, e.g. SC fences, `synchronize`).
  Each must be audited for TruSt mode.
* Programs that are not deterministic given their reads (time, `rand`,
  uninstrumented I/O) are detected but not supported.

## 11. Review outcomes (rev 2)

An independent review (Fable) of rev 1 found the following.  Status as of
this revision:

**Exploration (fixed in trust.cc).**

* *C1, no early break.*  With rf-equivalence the maximality test depends on
  `r` through `GetConsCO(G \ D)`, so "older candidates delete a superset"
  does not imply failure.  `calcRevisits` now tests every candidate and stops
  early only on failures that are monotone in the candidate (a deleted
  non-revisitable event, a deleted write already read by an earlier read, a
  deleted read not reading the latest deleted write before it).
* *C2/C3, kept set.*  `K = {stamp <= stamp(r)} \ {r} U strict-porf-prefix(a)`.
  `maxKept(loc(r))` is computed without `r` (its own coherence edges would
  make whatever it reads look maximal) and without `a`.
* *C4, tie-break.*  Ties among co-sinks are broken by a graph-determined
  order (structural thread path, then index), not by stamps.  The same order
  is used for `next_P`.  Thread paths are (creation index in the parent)*,
  so they do not depend on exploration history (review M3).  The ctid used
  for indexing is still history-dependent; only comparisons use paths.
* *C5, SC.*  `-g` bypasses all of C11Tester's execution-order SC logic
  (`get_last_seq_cst_write/fence` return NULL), and consistency with SC is
  decided exactly by `sccheck.cc`: coherence edges derived from hb and rf,
  RMW atomicity closure, then a search over unordered co pairs pruned by
  RC11 psc acyclicity.  The same search, fed with the kept events in
  structural order, is the deterministic GetConsCO used for maxKept when the
  kept graph contains SC events.  The appendix of the TruSt paper does not
  prove the rf variant with a GetConsCO; we validate by comparison with GenMC
  (and later a brute-force enumerator).

**Runtime (fixed).**

* `main` returning does not end the program in `-g` mode (GenMC semantics):
  its exit waits for the other threads.
* `__VERIFIER_assume` / `cds_assume` block the thread; such executions count
  as blocked, never as deadlocks.
* Pre-existing C11Tester bugs found by the comparison: `CycleGraph::addNodeEdge`
  dropped RMW-chain edges from an initial-value write (seq 0 looks reachable
  from everything); `model_assert` overflowed its buffer; `pthread_exit`
  under TLS bypassed thread teardown.
* Replay postpones the read revisited by the frame's backward revisit, so
  that its RMW write part is added after all kept events.  A CAS whose
  recorded source does not hold the expected value adds no write, and is no
  longer postponed.  Postponing it let new writes compute their revisits
  before the CAS existed (missed executions in ipr/ry+awx+2rmwx+rmwxwy,
  synthetic/weak-cas-loop, lapor/complex-lock).
* An execution abandoned between the two parts of an RMW left
  `chosen_thread` set, and the next execution crashed.
* The lock word of a pthread mutex lived in a lazily heap-allocated
  `cdsc::mutex`, so its address changed between executions and replays
  failed (ipr/lock-inplace2).  In `-g` mode the word now lives in the user's
  `pthread_mutex_t`.
* Race detector: a new thread runs on a stack and TLS block that a finished
  thread may have used (glibc caches them).  Its shadow memory is now
  cleared at thread start, as ThreadSanitizer does.  Before, the reuse caused
  false races, e.g. on a `__thread` variable in
  data-structures/treiber-stack.
* In `-g` mode a finished thread's real pthread is joined only when the
  execution ends.  Joining it earlier let glibc hand its stack and TLS to the
  next thread, so a new `__thread` atomic inherited the old one's writes
  (infr/TLS2).  An attempt to give threads fixed stacks with
  `pthread_attr_setstack` deadlocked inside glibc (it frees the DTV through
  our malloc under its stack lock) and was dropped.
* `r_modification_order` checked for a cycle from `rf` to an hb-earlier
  write `w`, but the edge is added from the end of `w`'s RMW chain.  It now
  checks from the chain end (`CycleGraph::wouldCycle`); synthetic/wb3
  produced an incoherent execution before.
* Atomic min/max/umin/umax/nand were not instrumented (left native), so the
  model missed their writes (infr/atomic-min-max).
* Race detector (both modes): an atomic store was recorded with its own
  clock, so a thread that synchronized with exactly that store (cv[writer]
  equal to the store's clock) was reported racing with it on a later plain
  read of the location.  Atomic writes are now recorded just before their
  action (clock − 1).  This was the race reported on
  data-structures/fcombiner-async (release store, relaxed read, acquire
  fence, plain read).
* Maximality of a backward revisit looked for the latest deleted write
  before a deleted read by stamp.  A materialized NA write gets its stamp
  when first read, after events it precedes in program order, so a read of
  the thread's own earlier plain store was judged non-maximal and the
  revisit refused: data-structures/fcombiner-async missed every execution
  where the second thread's first fetch-and-add came first (18 of 24).
  Deleted writes are now ordered by execution time (sequence numbers).

**Open.**

* *C6, NA writes.*  Stamped at lazy materialization (after the read that
  triggers it).  Should be kept iff the preceding event of its thread is
  kept and ordered right after that event, never treated as a revisiting
  write.  Maximality checks now order NA writes by execution time (see the
  fcombiner-async fix above); other uses of stamps may still assume stamp
  order is execution order.
* *C6, races.*  An atomic read followed by an unsynchronized plain store is
  not reported in `-g` mode (shadow memory does not record atomic reads).
* *M2.*  Sleep and yield are explored only in the physical order: a
  sleeping thread runs again when no other thread can (the one that has
  slept longest first).  Mutexes, barriers, rwlocks, condition variables,
  semaphores and futexes are encoded as atomics (section 4.5).
* *M4.*  Thread stacks/TLS are allocated in physical creation order, so
  stack-allocated atomics can change address under replay.
* *M5.*  GenMC's optional atomicity-violation optimizations are not
  implemented (only more pruned executions result).
* *M8.*  Add an in-tool brute-force enumerator for small tests, and value-trace
  comparison against GenMC.
* Spin loops: `-b NUM` (default 100000) bounds a single
  execution: a thread with more than NUM/10 events blocks at its next
  spin-loop backedge, and an execution with NUM events is cut off.  Both
  count as blocked, and the run reports how many were cut off (exploration
  is then incomplete).  The number of executions of such programs still
  grows exponentially with the bound.

**Known model difference with GenMC v0.20.**  On litmus Z6.U and WWmerge1,
GenMC v0.20 (mo mode) rejects one rf-class that RC11 as published allows
(Z6.U is the RC11 paper's own example of an allowed weak outcome; in WWmerge1
the hb path starts at an SC write and reaches the SC read through an
acquire load, so it is not in `po|<>loc;hb;po|<>loc`).  Our counts (14, 18)
equal GenMC's legacy `expected.rc11.wb.in` values.  GenMC's checker is
generated by Kater from a model file not included in the repository, so we
have not pinned down which strengthening it uses.
