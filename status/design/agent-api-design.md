# C11Tester for LLM agents: design (draft 1, 2026-12-11)

## 0. Goal

C11Tester is a bug-finding tool whose primary user is an LLM agent. The
agent drives it from Python scripts and MCP tool calls: it finds where
threads interact, sets up a tricky scene in a real program (in situ, with
no unit test), model-checks that scene exhaustively, reads the trace of
any bug, and keeps what it found as robust regression tests.

The pieces (user, 2026-12-11):
1. **Fast randomized execution that shows where threads conflict**, so the agent knows
   where to look.
2. **Instructions that drive an execution to an arbitrary point**, robust
   to code changes.
3. **Windows for model checking**: a start point, the threads involved,
   and an end point per thread.
4. **Maps for navigating** the execution space.

Plus three that came out of the discussion:
5. **Scene setting:** pause and resume threads at arbitrary, state-dependent
   points. Bugs depend on state, not just on which operations run: a
   hashtable put is buggy only when it triggers a resize with a concurrent
   get.
6. **Bindings complete enough that a model could drive the random tester through
   every execution itself.**
7. **Traces that explain a bug.** Fixing comes second; a model checker's
   trace is most of what a fix needs.

Not goals: a human UI, and source changes in the program under test
(annotations are optional, never required).

## 1. Design principles (LLM first)

1. **Python first, MCP second.** Agents mostly drive tools with Python
   scripts. The Python library is the primary interface; the MCP server
   is a thin wrapper over the same protocol, for agents without a shell.
   Every capability exists in both.
2. **Push loops into the tool.** A round trip costs an agent far more
   than a call costs the tool. Searches ("run until this scene holds",
   "explore until a bug") run in the tool, with budgets. Python loops are
   for strategy, not for single steps. Batching: one request may carry
   several commands.
3. **Every reply is JSON, self-describing and compact.**
   - Ids are stable and reusable in later commands.
   - Long results are paged; a reply says how to get more (`"more": {...}`).
   - Costs are reported: wall time, executions run, states kept.
4. **Errors say what to do next.** A refused window names the reason and
   the nearest thing that would work. A search that fails reports how
   close it got ("T1 reached resize 0 of 500 tries; T1 reached put 500
   times; the table never grew past 6 of 8 entries").
5. **Deterministic.** Everything is a function of (program build, seed,
   options, commands), as sessions are today. An agent can rerun anything
   and get the same answer.
6. **Honest claims.** "Exhaustive" is only said with its scope: which
   threads, from which scene, to which end points, with which threads
   frozen, under which memory-model mode.
7. **Self-documenting.** `describe` returns the command schema as JSON;
   the Python library is generated from or checked against it. One agent
   guide (doc/agent-guide.md) with worked recipes is the entry point.
8. **Randomized execution speed is untouchable.** Anything that costs in plain randomized execution
   is behind a flag; the budget is 3%.

## 2. Concepts

| concept | meaning |
|---|---|
| program | a binary built with CDSPass, plus its arguments and environment |
| execution | one run of the program under C11Tester |
| cursor | a point in an execution: just before a scheduling choice |
| state | a numbered cursor position, kept so the session can return to it |
| thread name | a stable name for a thread (§3), not its runtime id |
| point | a place in one thread's run: a code position, possibly with a count and a condition (§4) |
| scene | a set of conditions over several threads that a cursor can satisfy (§5) |
| hold | a paused thread: never scheduled until released (§5) |
| window | model checking from a scene: chosen threads, an end point per thread, the rest frozen (§6) |
| result | what a window found, with its scope; a complete result is a small proof (§6) |
| choice | one option at the cursor: a thread to run, a write to read, a CAS failure, a notify victim, a timeout (§7) |
| conflict | two source sites in different threads touching the same memory, one writing (§8) |
| trace | the events of one execution, with reads-from and the bug's cause (§9) |
| map | the persistent record of all of this for one program (§10) |

## 3. Thread names

Runtime thread ids depend on creation order, which changes with code and
schedule. Each thread gets a name:

    main/worker@pool.c:40#2

meaning: created by `main`, at `pool.c:40`, the third thread created at
that site by that parent. A thread that calls `pthread_setname_np` (or
`std::thread` with a name helper) can be named by that too. Every reply
gives both the runtime id and the name; every command accepts either, or
a unique prefix (`worker#2`).

## 4. Points

A **point** is a place in one thread's run. The grammar (also accepted
as nested JSON, and built with Python helpers):

| point | meaning |
|---|---|
| `at=FILE:LINE` | about to run an instrumented action at that line |
| `enter=FUNC` / `return=FUNC` | entering or returning from a function |
| `in=FUNC` | anywhere inside FUNC (its frame is on the stack) |
| `...#K` | the K-th time (counted from the scene's start, or from execution start) |
| `read(FILE:LINE)==V`, `!=`, `<`, ... | the read at that line returned V |
| `cas(FILE:LINE)=ok` / `fail` | a CAS's outcome |
| `store(FILE:LINE)>V` | the value about to be stored |
| `mem(SYM+OFF:SIZE)==V` | program memory, by symbol: its latest value, read without disturbing the execution |
| `blocked`, `blocked-on=OBJ`, `holds=OBJ` | thread status |
| `ended` | the thread has finished |

Points combine with `&`, `|` and `!`. Function names accept demangled C++
names and simple globs (`*HashMap::resize*`).

**What this needs:**
- **Function events.** CDSPass already calls `cds_func_entry`/`cds_func_exit`,
  but only for functions containing atomics or volatiles, and the runtime
  ignores them. Under a new pass option, every instrumented function gets
  them. The runtime keeps a per-thread shadow stack only when a session or
  a point needs it; otherwise the hook returns at once. Measure the cost
  on call-heavy programs; if over 3% with the hook idle, make it a build
  flag that the agent guide recommends for test builds.
- **Symbols:** ELF symbol tables of the program and its libraries, via
  `dl_iterate_phdr`, at session start. Fields by name from DWARF come
  later.
- **Values:** a read's value is in its action. A memory value is the
  latest write in modification order (atomics) or the current byte
  contents (non-atomics).

## 5. Scenes and holds

**Holds:**

    hold T            pause T now
    hold T at=POINT   pause T when it reaches POINT (it does not run POINT's action)
    release T         T can be scheduled again
    holds             list the holds

Randomized execution (`step`, `run_until`, `random`) never schedules a held thread. When
every unheld thread is blocked or finished, the reply says **stalled**, with
the reason ("T3 is waiting for mutex m, held by held thread T1"). It is
not reported as a deadlock. Holds are part of a state: `restore` brings
them back.

**Scenes:**

    run_until SCENE [tries=K] [max=N] [strategy=random|steer]

SCENE is a set of points, one or more per thread:

    T1: in=resize & T2: enter=get

`run_until` explores randomly from the cursor until every point holds at once,
restarting from the cursor up to K times. Each thread is held as soon as
its point is reached, so threads that arrive early wait for the others.
The reply on failure reports, per point, how often and how far each
thread got.

`steer`: bias the random tester toward threads that have not reached their
points yet, and away from threads that have. It is cheap, and often
turns a 1-in-1000 scene into a 1-in-10 one.

`scene save NAME` stores the cursor as a **scene** (§10): its description
(the SCENE text and holds) plus the exact script that reached it.

## 6. Windows from scenes

    window threads=T1,T2 end=T1:return=resize,T2:return=get [budget=N]
    explore [N] [stop]

- **The threads** are the window's threads. Every other thread is
  **frozen**: it is not run inside the window. If the window cannot
  finish without a frozen thread (a window thread waits for a lock held
  by a frozen one), that execution ends as **stalled**, and the result
  says which frozen thread was needed.
- **An end point per thread:** a point. When a window thread reaches its
  end, it stops. An execution is complete when every window thread has
  stopped or ended.
- **A result:**

      {"window": 3, "scope": {"scene": "T1: in=resize & T2: enter=get",
        "threads": ["T1", "T2"], "frozen": ["T3", "main"],
        "end": {...}, "mode": "rc11"},
       "exhaustive": true, "executions": 214, "complete": 190,
       "stalled": 0, "buggy": 3, "groups": [...]}

  With `"exhaustive": true` and no bugs, this is a small proof: for this
  scene and these threads, every interleaving and every read reaches one
  of the listed outcomes. Results are saved with the scene, and can be
  rechecked after a code change (§10).

This generalizes today's `window` (all threads, `at=`/`events=` stops).

## 7. The choice tree

**`choices`** lists every option at the cursor, each with a stable label:

    {"choices": [
      {"label": "T1", "kind": "thread", "next": "store ht.c:120 table->size", "name": "main/worker@ht.c:200#0"},
      {"label": "T2", "kind": "thread", "next": "load ht.c:88 table->buckets"},
      {"label": "T2 rf=W17", "kind": "read", "write": {"thread": "T1", "at": "ht.c:131", "value": "0x7f..."}},
      {"label": "T2 rf=W9", "kind": "read", "write": {"thread": "main", "at": "ht.c:40", "value": "0x7f..."}},
      {"label": "T3 cas-fail", "kind": "cas", ...}]}

The options include the reads-from candidates of a thread's next read,
CAS spurious failure, notify victims and timeouts: everything `pick`
accepts. `pick LABEL` takes one.

**Fast backtracking.** Each state can keep a fork snapshot (step 6's
nested snapshots), so `restore` is instant. An LRU cache bounds them
(`--keep-states=N`); evicted states fall back to replay.

**The completeness test:** a Python depth-first search using only
`choices`, `pick` and `restore` enumerates every execution of small
programs. Its set of distinct execution graphs equals `-g`'s.

## 8. The conflict map

Collected during randomized execution under `--conflicts` (off by default). For each
pair of source sites (A, B) in different threads that touched the same
memory, at least one writing:
- the number of executions in which A ran before B, and B before A;
- for each read site, which write sites it has read from, and whether it
  ever read a write that was not the latest (stale);
- whether the pair is atomic or non-atomic, and whether a lock was held
  (locksets, so the agent can see what protects it).

Per-thread counters are merged at the end of each execution, keyed by
site pair, not by address; that bounds the cost.

**Queries:**

    conflicts [top=N] [file=F] [func=F] [one-order] [never-stale] [unprotected]

**Ranking** is by "interesting and under-explored": a pair seen in only one
order, a read that never read stale, an unprotected pair.

**`suggest`** turns the top conflicts into scenes and windows, ready to run:
"hold T1 at ht.c:120, run T2 to ht.c:88, window T1,T2 to the end of
their calls".

## 9. Traces and explanations

    trace [EXECUTION] [threads=...] [around=SITE] [format=json|text]

The trace gives each thread's events in order: site, function, value
read or written, and which write each read read from (with that write's
thread and site). It also marks the happens-before edges that matter.

    explain [EXECUTION]

For a buggy execution, `explain` gives the bug's causal slice: only the
events the bug depends on through reads-from and program order, cut to a
readable size. It also lists the data races in that slice.

    diff E1 E2

`diff` takes two executions of one window with different outcomes and
lists the reads that differ ("in E2, T2's load at ht.c:88 read T1's
store at ht.c:131 instead of main's at ht.c:40"). This is often the
shortest explanation of a bug.

## 10. Persistence: scenes, results and the map

Each program gets a directory, by default `.c11t/` next to the binary.
- **Scenes** (JSON): the description (points and holds), the exact script,
  the seed and options, and the fingerprint of the build (a hash of the
  binary's text and of the source files' contents).
- **Results:** a window's scope, its outcome groups, and the bug scripts.
- **The map:** the conflict map so far, plus the scenes and results.

**Replaying a scene:** follow the exact script first. If it diverges (the
code changed), search again with the description, and save a new exact
script. The reply says which happened. This makes a scene a regression
test that survives code changes when it can.

**After a code change,** `map check` lists which scenes still replay
exactly, which re-found their description, and which are lost, and
reruns the saved windows.

## 11. The Python library

The library is the `c11t` package, with `c11t.mcp` for the MCP server.

```python
import c11t

prog = c11t.Program("./hashtable", args=["--ops", "1000"])

# 1. random with conflicts
rep = prog.run_random(runs=2000, conflicts=True)          # one-shot, no session
for c in rep.conflicts(top=10, one_order=True):
    print(c)                                         # sites, orders seen, locks

# 2. set a scene and model check it
with prog.session(seed=7) as s:
    T1, T2 = s.threads("worker#0", "worker#1")
    s.hold(T2, at=c11t.enter("get"))
    s.run_until(T1.inside("resize"), tries=200, strategy="steer")
    s.hold(T1)
    w = s.window(threads=[T1, T2],
                 end={T1: c11t.ret("resize"), T2: c11t.ret("get")})
    res = w.explore()
    print(res.exhaustive, res.counts, res.frozen)
    for bug in res.bugs:
        print(bug.explain())                         # the causal slice
        bug.save_regression("resize-vs-get")         # scene + window + expected outcome

# 3. drive the choice tree yourself
with prog.session() as s:
    def dfs():
        for ch in s.choices():
            with s.branch():                         # restore on exit, by fork snapshot
                s.pick(ch)
                if s.ended: yield s.execution()
                else: yield from dfs()
    n = sum(1 for _ in dfs())
```

**Library principles:**
- **Plain objects with docstrings and type hints.** `help(c11t)` is
  enough to start.
- **Exceptions carry the structured reply:** `e.reply` holds what the
  tool said, and `e.hint` what to try next.
- **Sessions are processes,** so `c11t.pool(n)` runs independent sessions
  or randomized runs in parallel.
- **The library is generated from the `describe` schema,** so it cannot
  drift from the protocol.


### 11.1 How Python connects (user question, 2026-12-11)

Options:
- **In-process binding (ctypes into libmodel): no.** The model checker owns
  the process: it replaces the scheduler, snapshots memory and forks.
  Python inside it would be snapshotted and forked too.
- **Python launches the program and owns the session:** what
  c11session.py does today. Python listens on a socket; the program
  connects; the session dies when the client goes.
- **Attach to a running checker: yes, and the default.** LLM agents run
  many short Python scripts, not one long one. If the session dies with
  each script, every script must rebuild its state from scratch. So a
  session must outlive its client.

Design:
- **A session is a named, persistent server process.**
  `c11t.start("./ht", name="ht-resize", seed=7)` launches it detached; it
  listens on `.c11t/sessions/<name>.sock` and writes its pid and
  metadata next to it.
- **Attach:** `c11t.attach("ht-resize")` from any later script, or from
  the MCP server. `c11t.sessions()` lists the live ones, with their
  cursor and state.
- **One controller at a time.** A second client may attach read-only
  (state, outcomes, trace), or take control explicitly (`take=True`). A
  disconnect never ends the session or a running explore. Long commands
  (explore, randomized execution, run_until) run in the server; a client that drops can
  reattach and collect the result (`s.wait(job)`), so a script timeout
  never loses work.
- **Lifetime:** `s.stop()`, an idle timeout (default 1 hour), or
  `c11t.stop_all()`. Sessions are cheap to keep: one process tree.
- **The MCP server is just another client** of the same named sessions,
  so an agent can mix MCP calls and Python scripts on one session.
- **The protocol stays JSON lines over a Unix socket.** The Python package
  is generated from `describe`; any language can speak it.

This changes today's behaviour, where the session ends when the client is
gone (doc/session.md); keep that as an option (`--session-once`) for
regress.

The MCP server keeps one session per id and exposes the same commands as
tools. Maps, traces and scenes are MCP resources.

## 12. Plan

The primitive steps (§7 of mode-switch-design-v3) stay: steps 8 (mutex)
and 12 (fds) are finishing; steps 9, 10, 11, 13 and 14 resume after this
milestone, because windows over condvars, futexes and semaphores are
still needed. Each step gets one gate review; majors only.

| step | what | acceptance |
|---|---|---|
| A1 | thread names; function events (pass option, shadow stack); symbols | names stable across schedules; speed within 3% with hooks idle |
| A2 | points and scenes: `hold`/`release`, `run_until SCENE`, `steer`, stall reports | the hashtable resize scene reached; a stall explained; holds survive `restore` |
| B | windows from scenes: chosen threads, frozen threads, end points per thread, results with scope | the window oracle on frozen-thread windows (= `-g` on the program with the frozen threads removed at the cut); results recheck |
| C | `choices` and fork-backed `restore`; `branch()` | the Python DFS equals `-g`'s graph set on the small corpus; restore is O(1) |
| D | conflict map, `conflicts`, `suggest` | speed when off unchanged; when on, reported cost; on known-bug corpus programs, the bug's sites rank in the top 10 |
| E | `c11t` package, persistent named sessions with attach (§11.1), `describe`, MCP server, `trace`, `explain`, `diff`, agent guide | an agent with only the guide finds a seeded bug in an unfamiliar program; MCP and Python give the same replies |
| F | scenes and results on disk, robust replay, `map check` | a scene survives a code edit that shifts lines and adds a call |

**The evaluation:** the bugs in the benchmark corpus (status/), found by an
agent from scratch with only the guide. Measure the tool calls and the
wall time to the first bug, and compare with plain randomized execution.

## 13. Open questions

1. A frozen thread in a window: freeze it in place (above), or let it run
   to completion first? Freezing is exact and small; running to
   completion is closer to "the rest of the program". Proposal: freeze,
   with `frozen=run` as an option later.
2. The function-event cost: build flag or always on? Decide by
   measurement in A1.
3. What a scene's description can say about memory without DWARF.
   Symbols plus offsets for A2; fields by name later.
4. Whether `steer` should become a general coverage-guided scheduler
   driven by the conflict map (D), PCT-style.
