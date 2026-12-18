# Architecture and maintainability suggestions for codex (2026-12-18)

Goal: make the codebase reasonable for people to work on, without disrupting features in flight. Do the documentation items first; schedule the refactors for when the current feature push settles. Keep `test/regress/run.sh` and the GenMC differential suite green throughout. These are suggestions, not evaluation work (see HANDOFF.md).

## 1. Documentation in the code repo (highest payoff, no code risk)

1. **`ARCHITECTURE.md`.** Cover:
   - the module map (what each of the ~53 .cc files owns);
   - the life of an execution, from snapshot to worker to execution to rewind or exit;
   - the process model: snapshot, pipelined fork, in-process workers, session server and client;
   - randomized execution vs `-g`/`-G` vs windows vs sessions;
   - where the trace hash, scripts and the result file come from.
2. **The restore contract.** The runtime above it asks only for "the next execution from the snapshot". In-place rewind, pipelined fork, and the mid-run switch when a worker goes dirty are hidden below it. List what "dirty" means and where it is decided. Keep pipelined fork: it is the required fast fallback for whatever in-process restore cannot rewind.
3. **`CONTRIBUTING.md`**, with the hard invariants that today live only in review notes:
   - libmodel must not call the program's mem*/str* functions;
   - never allocate in shared memory, during an execution, anything whose address can become an action's location or value;
   - which fds libmodel owns, and how program I/O must treat them;
   - signal masking and trampoline rules (TI-8);
   - what in-process restore must rewind, or else mark the worker dirty;
   - the libmodel and CDSPass version pairing;
   - C++20 memory model only; shared_ptr assumed correct.

   Add how-tos: adding a syscall wrapper, a session command, a regress test, or a parameter.
4. **Move durable knowledge into `doc/`.** Design decisions now in the benchmarks repo's `status/` files (tool-issues history, design notes) belong in the code repo; leave only live tracking in benchmarks. Comments that cite "TI-nn"/"gate nn" should state the rule itself, with the TI number as a footnote.

## 2. Tests

5. **A smoke tier under 2 minutes** (`make check-quick`) covering each mode once: randomized execution, -g, -G, window, session, inproc, fork, replay, Python, MCP.
6. **Quarantine or fix timing-dependent tests** (`stop-run-grace.c`, `stop-run-reaped.c`, `window-lazy-forgot.c`, `stop-run-*` when run in the background). Label them so a red run means something.
7. **A restore switch-over tier.** Force workers dirty at random points mid-batch, mixing inproc and pipelined fork, with `--restore-check` comparing against fresh forks. The hand-off is the most fragile path.
8. **A mode-combination matrix.** Most gate-review bugs sat where two modes met (windows × sessions, inproc × signals, merged blocks × -g). Run a small fixed set of programs across the meaningful combinations, rather than adding tests one feature at a time.

## 3. Structure (after features settle)

9. **Split `session.cc` (6.2k lines)** along its existing seams: protocol and parsing, command handlers, window bookkeeping, reply formatting.
10. **Split `execution.cc` (6k lines) and `trust.cc` (5.2k lines)** where there are natural boundaries (e.g. RMW and CAS handling, SC checks, revisit generation). Keep hot paths inlined; benchmark before and after (speed table in TI-43/TI-61).
11. **One configuration table** (doc plus a single source in code) covering every option (~31), parameter field (~48) and `C11TESTER_*` environment variable (~21), with purpose, owner, mode and status (stable/debug/deprecated). Retire debug-only knobs, or move them behind one `C11TESTER_DEBUG=` switch.
12. **Shrink mutable global state.** Group per-run and per-execution state into explicit structs, so that restore, sessions and tests can reason about what is reset when.
13. **A consistent style.** Pick one (the existing CDSChecker-derived style is fine), write it down, and add a format check for new code only.

## 4. Interfaces

14. **Stable result schemas.** Version and document the JSON of the result file, session replies and MCP results in one place. Python and MCP should read them through one parser.
15. **Error messages that name the fix.** For example, a wrong option suggests the right one; an incomplete -g says why and what to try. The bugfind pilot showed agents lose most of their time to silent or misleading output.
