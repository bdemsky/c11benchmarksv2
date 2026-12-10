# C11Tester MCP interface: design notes from the intended user

Status: draft, rev 1 (2026-12-08).  Written by Claude, which is the intended
client: an LLM agent hunting concurrency bugs in C/C++11 code.

## 1. What an agent actually needs

How I find a concurrency bug today: read the code, form a hypothesis ("the
consumer can see the node before its `next` field is published"), write a
small harness, run it, look at failures, refine.  The expensive steps are
(a) *reaching* an interesting state, (b) understanding *why* a value was read,
and (c) knowing whether I have looked at *everything* in a small region.
Constraints that shape the interface:

* **Tokens are the budget.**  Every response must be compact, structured and
  bounded: summaries first, details on request, never raw multi-megabyte
  traces.  Truncation is explicit ("37 more events; ask with offset=40").
* **Source-level, not address-level.**  Events are reported with
  `file:line` and function, variables by name (from debug info) when
  possible, with the address as a secondary field.
* **Stable handles.**  Executions, events, checkpoints and sessions have ids I
  can quote back later.  Any reported execution can be replayed exactly.
* **Determinism.**  The same call on the same state gives the same answer,
  unless I asked for randomness and gave a seed.
* **Long jobs are asynchronous**, with progress and a hard budget (time,
  executions), so I can stop early when the answer is already clear.

## 2. Concepts

* **Session**: one compiled program plus its arguments and environment, run
  under C11Tester.  The instrumented build is done by the server.
* **State**: a paused point of one execution: each thread is at a visible
  operation (atomic access, fence, lock, thread op) or finished or blocked.
* **Event**: an executed visible operation: `T2#14 load_acquire(head)
  = 0x55..a0 from T1#9 @ queue.c:88`.
* **Candidates**: for a thread paused before a load, the writes it could
  read *now* consistently with the memory model, each with value and source.
  This is the single most useful piece of information for weak-memory bugs,
  and C11Tester computes it anyway.
* **Checkpoint**: a saved state that can be restored (initially by replay
  from the start; later by snapshot).
* **Window**: a start state plus per-thread stop conditions; the region that
  `model_check` explores exhaustively.

## 3. Tools

### 3.1 Building and running

| tool | purpose |
|---|---|
| `build(sources, flags)` | compile with the CDSPass plugin; returns errors with file:line, or a `program_id`. Accepts a harness written by the agent. |
| `fuzz(program_id, runs, seed?, budget)` | random testing; returns distinct bugs (deduplicated by kind and location) with one shortest replayable execution each, plus outcome counts. |
| `model_check(program_id \| window, budget, outcome?)` | TruSt exhaustive exploration; returns: complete / blocked / buggy counts, whether exploration finished, distinct outcomes with one witness execution each, first bug found. |
| `profile(program_id, runs, seed?)` | aggregate what many fuzzing runs observed (below). |
| `job_status(job_id)` / `cancel(job_id)` | progress for long runs. |

`profile` output, keyed by stable source-site ids and ranked:

1. **Conflict map**: cross-thread site pairs on the same location (at least
   one write): frequency, whether hb-ordered (and by which synchronization)
   or racy, and in what fraction of runs.
2. **rf coverage per load site**: which store sites it read from, how often,
   whether it ever read a stale (non-mo-latest) value, and the **frontier**:
   writes that were consistent candidates but never chosen (untested
   behaviours, natural targets for guided runs or windows).
3. **Synchronization coverage**: release/acquire pairs that synchronized;
   acquire loads that never did (suspiciously weak orders).
4. **Contention**: CAS failures per site, retry/spin iteration counts, lock
   contention.
5. **Failure correlation**: predicates such as "load@q.c:88 read stale from
   store@q.c:40", ranked by correlation with assertion failures.
6. **Observed value ranges** per atomic site (invariant hints).
7. **Suggested windows**: code regions with dense conflicts.

`outcome` is an optional expression evaluated at the end of each execution
(e.g. `"r1,r2"` over named globals or values the program prints with
`c11t_observe("r1", r1)`), so I get outcome *sets* rather than raw counts.

### 3.2 Interactive exploration

| tool | purpose |
|---|---|
| `start(program_id, args)` | new session, paused at the first visible operation of `main`. |
| `state(session)` | per thread: status, pending operation with source location, short call stack; plus number of events so far. Compact. |
| `step(session, thread, n=1)` | run a thread `n` visible operations. |
| `run_until(session, condition, policy)` | run until a condition holds: thread reaches `file:line` or function, an access to a variable, a value condition, event count, or a bug. `policy` picks threads: `random(seed)`, `round_robin`, `prefer(T…)`, `only(T…)`. |
| `pause(session, threads)` / `resume(...)` | exclude threads from scheduling (to force an interleaving). |
| `candidates(session, thread)` | for a paused load (or RMW, CAS): the possible writes with value, writer event, source line, and for each excluded write *why* it is excluded (hb-before a newer write, coherence with an earlier read by this thread, RMW atomicity, SC). |
| `choose(session, thread, write_event)` | make the paused load read from a chosen candidate, then execute it. |
| `read(session, variable \| address, size)` | current memory contents (non-atomic view) and, for atomics, the mo-latest value and the set of values readable by each thread. |
| `checkpoint(session)` / `restore(session, checkpoint_id)` | branch exploration. |
| `explain(session \| execution, event)` | why this event happened as it did: its rf, the hb path that made other writes invisible or visible, release sequences, synchronization edges. |

### 3.3 Windows: exhaustive checking of a region

`window(session, stops)` takes the current state as the start and, per
thread, a stop condition (`file:line`, function return, N operations, or
`finish`).  `model_check(window, …)` explores every consistent execution of
the window: weak behaviours that cross the start (stores not yet visible to
all threads) are preserved because the prefix's writes remain rf candidates.
Threads that reach their stop become unavailable; an execution where all
threads are stopped, finished or blocked is complete.  This is the core
workflow: drive to "just before the interesting updates", then check that
region exhaustively instead of the whole program.

### 3.4 Executions and counterexamples

| tool | purpose |
|---|---|
| `execution(exec_id, view)` | views: `summary` (bug, outcome, length), `threads` (per-thread event lists with sources), `focus(var…)` (only events on some locations, plus their rf/mo), `graph` (rf/hb/mo edges). Paginated. |
| `replay(exec_id, until?)` | open a session at any point of a recorded execution. |
| `minimize(exec_id)` | shrink a buggy execution: fewer context switches, fewest weak (non-SC) reads. |
| `classify(exec_id)` | does the bug survive if all atomics are made `seq_cst`? if only acquire/release are strengthened? Says whether the bug is a weak-memory bug and which accesses' orders matter. |
| `diff(exec_a, exec_b)` | first divergence and the reads that differ. |

### 3.5 Fix checking

`recheck(program_id_new, exec_ids)` replays earlier counterexamples (by
source-level event matching, since addresses and lines move) and reruns the
same `model_check` window on the patched program.

## 4. Output format

JSON with short keys and a human-readable `text` field.  An event is one line:

```
T2#14 R.acq head=0x7f..a0 <- T1#9  queue.c:88 dequeue()
```

Bugs: kind (assertion, data race, deadlock, uninitialized load, use after
free), the events involved with source lines, and the execution id.  Data
races report both accesses with stacks.

## 5. Implementation sketch

* An MCP server process (Python or Rust) manages sessions; each session is a
  C11Tester process controlled over a pipe with a small line protocol.  The
  runtime gains a *controller* hook at its scheduling point (the same hook the
  TruSt driver uses): instead of picking a thread or rf itself it asks the
  controller.  This makes the scheduler pluggable: random fuzzer, TruSt
  driver, interactive controller, and window = interactive prefix + TruSt
  suffix.
* Candidate computation and `explain` reuse `build_may_read_from` and
  `r_modification_order`, recording the reason each write is rejected.
* Checkpoints: replay from the start using the recorded decisions; later,
  snapshot (fork, or the mprotect-based scheme) at checkpoints.
* Debug info: map return addresses / `position` strings to `file:line` and
  globals to names via DWARF (libdw), loaded once per program.

## 6. Order of work

1. TruSt mode (doc/genmc-mode.md), since `model_check` and windows depend on it.
2. Controller hook plus line protocol; `fuzz`, `model_check`, `execution`.
3. Interactive tools: `start`, `state`, `step`, `run_until`, `candidates`,
   `choose`, `checkpoint`.
4. Windows, `explain`, `minimize`, `classify`, `diff`, `recheck`.

## 7. Research direction: LLM-guided whole-program checking

Interleavings of one update often collapse to a handful of outcomes.  An agent
can exploit that while the checker referees:

* **Operation summaries.**  The agent proposes a summary for an update
  ("atomically does X, returns A or B, may leave state Y"); window
  model-checking of that update, from each pre-state actually reached,
  confirms or refutes that its outcome set matches.  Whole-program
  exploration then executes confirmed summaries as single atomic steps
  (Lipton reduction / procedure summaries, with the abstraction proposed by
  the model and checked by the tool, not proven by hand).
* **Abstract-state pruning.**  At window ends, hash only agent-designated
  state (abstract data-structure contents) and prune continuations from
  already-seen abstract states; occasionally skip pruning to test the
  abstraction.
* **Pre-state selection.**  The agent steers execution to bug-prone shapes
  (empty, single element, ABA reuse, resize boundaries) before checking.

The result is "verified relative to the reached states", with every summary
checked where it is used.  Tools needed beyond §3: `summarize(window)` (the
outcome set of a window as abstract post-states), `assume_summary(...)`, and
state hashing with a user abstraction.

## 8. Open questions

* Expression language for `run_until` and `outcome` conditions: names of
  globals plus simple pointer chasing via DWARF, or only explicit
  `c11t_observe` annotations at first?
* How much of the C++ standard library to treat as opaque (instrumented as
  ordinary code, or modeled like mutexes)?
