# The program: a frame profiler's client library and its test client

`src/` is the source of a real-time frame profiler for games and other applications. An
application links the profiler's client library (`src/public/`, built as the single
translation unit `public/TracyClient.cpp`) and marks zones, frames, locks, memory
allocations, plots and messages in its code. The client collects these events from all
application threads into lock-free and locked queues; a profiler worker thread drains
the queues and streams the events over TCP to a server (the capture tool, `src/capture/`
and `src/server/`), which saves them to a trace file.

## The workload

The workload is the project's own test client `src/tests/tracy/test.cpp`, reduced in size
by `harness/make_test_small.py` (the generated source is `build/<kind>/test_small.cpp`):

- every endless `for(;;)` loop runs `TEST_ITERS` (2) times;
- `main` starts only three of the test's threads: `TestFunction` (nested zones, frame
  marks), `Lock1` and `Lock2` (contention on a profiled `TracyLockable(std::mutex)`,
  with lock marks), runs its own bounded frame loop, joins the threads and returns 0;
- `operator new`/`delete` are overridden to report every allocation and free to the
  profiler (from every thread);
- all optional client features that need the kernel, signals or extra helper threads
  are compiled out (`TRACY_NO_SAMPLING`, `TRACY_NO_SYSTEM_TRACING`,
  `TRACY_NO_CONTEXT_SWITCH`, `TRACY_NO_CRASH_HANDLER`, `TRACY_NO_FRAME_IMAGE`,
  `TRACY_NO_BROADCAST`, `TRACY_NO_CALLSTACK`, `TRACY_ONLY_LOCALHOST`).

`harness/run.sh` runs the program with a capture server (`build/server/tracy-capture`, a
native build of the project's own server) restarted in a loop on a free local port, so
the client's worker connects and streams events whenever a server is ready. Executions
are short, so many of them end before a connection is made.

What the program promises: the run ends with exit status 0; no thread crashes, hangs or
deadlocks; no data race on non-atomic data; every event a thread queues is delivered
intact (the right type and payload, nothing lost or duplicated) to a connected server.

The server (`server/`, `capture/`) is the workload's partner. It is not built with the
instrumentation; the code under test is the client library (`public/`).
