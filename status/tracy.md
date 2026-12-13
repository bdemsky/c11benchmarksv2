# M9 Tracy (wolfpld/tracy) — bring-up status

* Pinned SHA: `a62722b36a166e4fdc24493c3b1e1b52682775fd` (shallow fetch), `src/tracy`.
* Scripts: `scripts/tracy/` — `build_client.sh`, `build_capture.sh`, `make_test_small.py`
  (+ `test_small.diff`), `run_client.sh`, `run_capture.sh`, `classify.sh`, `repro/`,
  `debug/abortbt.so` (SIGABRT backtrace preload, debugging only), `out/` (logs).
* Container note: clang picks the gcc-16 runtime, which has no libstdc++ headers, so all C++
  builds pass `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15` (same as brpc/pcsx2).

Top atomic files (CSV): `server/TracyWorker.cpp`, `public/client/TracyProfiler.cpp`,
`public/client/TracyLock.hpp` (then `tracy_SPSCQueue.h`). The GUI (`profiler/`) is out of
scope. Two workloads, one per side of the protocol:

## A. Client: `TracyProfiler.cpp` + `TracyLock.hpp`

Build: OK. `scripts/tracy/build_client.sh` compiles `public/TracyClient.cpp` (unity TU: it
also contains the vendored moodycamel queue and rpmalloc, which stay instrumented; they
cannot be split out) and the test with `bin/c++ -std=c++17 -O2 -g` and Tracy's own options
`TRACY_ENABLE TRACY_NO_SAMPLING TRACY_NO_SYSTEM_TRACING TRACY_NO_CONTEXT_SWITCH
TRACY_NO_CRASH_HANDLER TRACY_NO_FRAME_IMAGE TRACY_NO_BROADCAST TRACY_ONLY_LOCALHOST
TRACY_NO_CALLSTACK` (turn off kernel tracing, signal-based sampling, crash signal handlers,
extra helper threads, UDP broadcast, libbacktrace symbolization). No PLAIN_SKIP/NATIVE.

Workload: protocol option (a), the project's own multithreaded test client
`tests/tracy/test.cpp`, size-reduced by `make_test_small.py` (diff in `test_small.diff`):
every `for(;;)` bounded to `TEST_ITERS`, main starts only `TestFunction`, `Lock1`, `Lock2`
(TracyLockable mutex contention) instead of 23 threads, and joins them after its own bounded
frame loop. A native `tracy-capture` is restarted in a loop in the same container, so every
C11Tester execution streams its profile to a real server (980/1000 captures complete).

| binary | executions | result | time |
|---|---|---|---|
| `test_small.c11` (ITERS=2), server | 1000 | 1000 bug-free, **0 races** | 100.7 s, 0.10 s/exec |
| `test_small_i10.c11` (ITERS=10), server | 300 | 300 bug-free, **0 races** | 30.8 s, 0.10 s/exec |
| `test_small.c11`, no server | 1 | bug-free | 0.64 s |

Native: 0.30 s (ITERS=2) / 0.62 s (ITERS=10) per run, dominated by the test's sleeps
(C11Tester apparently does not really sleep, so the instrumented run is not slower).
Commands: `scripts/tracy/run_client.sh 1000 out/client-srv-x1000.log server`,
`BIN=./test_small_i10.c11 scripts/tracy/run_client.sh 300 out/client-i10-srv-x300.log`.

## B. Server: `server/TracyWorker.cpp` (top file 1)

Build: OK. `scripts/tracy/build_capture.sh`: CMake `capture/` (CPM fetches zstd, PPQSort,
json into `deps/cpm-cache`; capstone from the system), RelWithDebInfo, with
`C11TESTER_PLAIN_SKIP='(/zstd/|/capstone/|tracy_lz4)'` (compression/disassembly, compute only;
zstd is a rule-V vendored lib). Native build in `build/capture-native`.

Workload: option (c), the project's own CLI server `tracy-capture -o out.tracy -a 127.0.0.1
-f`, instrumented, receiving from the native size-reduced client test (A), which is
restarted in a loop. The snapshot is the Worker constructor's first `std::thread`, before
the connection, so each execution connects anew. Clients live ~0.3 s and executions are
faster, so some executions reach a client that has already served a previous execution
and take the "client already connected" path.

`scripts/tracy/run_capture.sh 200 <log>` (note the `pad1..pad5` C11TESTER padding, tool
bug 3), CLIENT=`test_small.native`:

* 3 runs of `-x200` all **stopped early with `*** stack smashing detected ***`** (after 69,
  78 and 3 executions); the summary is never printed and the exit code is 0. With
  `debug/abortbt.so` preloaded (3/3 runs again) the failing canary is in
  `ModelChecker::switch_thread` (libmodel `+0x13fa7`, model.cc:535). The return address
  above it is garbage, so the stack was overwritten while the thread was switched out.
  Unresolved: either a C11Tester stack/context problem or an out-of-bounds write by Tracy
  that only happens under C11 weak behaviour. Native capture never crashes. Repro:
  `scripts/tracy/run_capture.sh 200 out/x.log; grep -c 'stack smashing' out/x.log`.
* Time: ~0.16 s/exec (78 executions in 12.8 s); one native capture session ~0.3 s (bounded
  by the client's lifetime).
* `[BUG] Deadlock detected` (7) and `[BUG] Deadlock detected (thread 3)` (5) reports in 69
  executions, mostly in "already connected" executions. Not triaged. A comparable native
  run of a second capture against a used client just keeps waiting in
  "Connecting..." (no clean comparison).
* Data races (1405 reports over the 4 logs, grouped in `out/capture-classified.txt`):
  - most are in `Worker::Write` / `FileWrite::WriteSmall` / `WriteTimeline*` on the main
    thread after `while( worker.IsConnected() )` ends. `IsConnected()` is
    `m_connected.load(relaxed)` (TracyWorker.hpp:709) and the Exec thread stores false with
    relaxed (TracyWorker.cpp:2932). So nothing orders the Exec thread's data writes before
    the main thread's reads: a C11 data race (the protocol's "C11-only" class unless shown
    otherwise).
  - `DoPostponedWorkAll`, `GetFrameCount`, `ThreadCompress::Save`: same pattern
    (main thread vs. Exec thread).
  - **Suspicious (possible tool false positive):** `m_netWriteCnt` at TracyWorker.cpp:2668
    (predicate of `m_netWriteCv.wait`) and :2670 (Network thread 3) vs :2855 (Exec thread 2).
    *Every* access to `m_netWriteCnt` is under `m_netWriteLock` (lines 2667, 2805, 2854,
    2996). Also `NetBuffer` `m_netRead.emplace_back/erase` under `m_netReadLock`. A small
    std::mutex + std::condition_variable repro with the same shape
    (`scripts/tracy/repro/cvcount.cpp`, Worker-like object on main's stack) does **not**
    reproduce it (0 races in 200 executions). This may be related to the stack corruption
    above.

## C11Tester tool problems

1. (Confirmed, minimal repro) **C11Tester's option parsing reuses the program's getopt
   state.** `parse_options` (main.cc:143) calls `getopt_long` on a fake argv built from
   `$C11TESTER` without resetting `optind`. If the program ran `getopt` on its own argv
   before the model was created (lazily, at the first pthread_create/atomic), `optind` is
   already advanced: C11Tester silently ignores its options (tracy-capture: `-x1` gave the
   default 10 executions), or it **segfaults inside getopt_long** when optind > its argc.
   Repro: `scripts/tracy/repro/getopt_x.c`:
   `dk cc -g getopt_x.c -o g && C11TESTER=-x2 dk ./g -o out -f` → SIGSEGV in getopt_long
   ← parse_options ← ModelChecker::ModelChecker ← pthread_create. (Without arguments it
   works.) Fix: save, set `optind = 0` (full reinit), then restore the program's
   `optind/optarg/opterr`. Workaround used: pad C11TESTER with 5 dummy words.
2. (Unresolved) Stack-protector failure in `ModelChecker::switch_thread` while running
   tracy-capture (see B). No minimal repro yet.
3. (Unresolved, maybe related to 2) Race reports on a mutex-protected counter (see B).
4. Like blink: when the process dies inside a run, no summary is printed and the exit code
   is 0.

## What remains

* Find the cause of the stack smash (run under gdb with every forked execution followed,
  or reduce the capture/client pair). Until then server-side runs stop after ≤78 executions.
* Make each capture execution get a fresh client (e.g. a client per port, or longer-lived
  on-demand clients) so the normal capture path is exercised every time.
* `tracy_SPSCQueue.h` (4th file) is the client's `m_symbolQueue` (Worker → symbol-resolution
  thread). It is mostly idle with `TRACY_NO_CALLSTACK`. A build with callstacks (libbacktrace,
  symbol worker thread) has not been tried.

## Rerun 2026-12-09 (tool e142e53: 50d7da7 free/realloc, 4f58438 condvar waiter fix, 93bbe49 libc getopt_long, new CDSPass)

Rebuild (all instrumented builds, new plugin; native builds unchanged):
* client: `KINDS=c11 scripts/tracy/build_client.sh` and `KINDS=c11 ITERS=10 SUF=_i10 scripts/tracy/build_client.sh`
  (`KINDS` added to the script, default `native c11`).
* server: `J=1 CLEAN=1 SKIP_NATIVE=1 scripts/tracy/build_capture.sh` (`--clean-first`, all 78 objects of
  `build/capture-c11`; same PLAIN_SKIP; log `scripts/tracy/out/build-capture-c11-rerun.log`).

Scripts: `run_capture.sh` no longer pads `C11TESTER` with `pad1..pad5`. With 93bbe49, libmodel calls
libc's `getopt_long`, so tracy's exported getopt port no longer matters: `-x3` gives exactly 3 executions.
It now runs in a throwaway container (own netns and /tmp, like `triage/run.sh`) and no longer uses
`pkill -f`. `run_client.sh` kills its capture loop by PID (`pidof`).

| run | executions | result | time/exec | change |
|---|---|---|---|---|
| client `test_small.c11` (ITERS=2) + native server, `run_client.sh 1000` | 1000 | 1000 bug-free, 0 races | 0.10 s | unchanged |
| client `test_small_i10.c11` + native server, `run_client.sh 300` | 300 | 300 bug-free, 0 races | 0.10 s | unchanged |
| server `tracy-capture` (c11), `run_capture.sh 3000` × 4, sequential | **12000, all runs complete** | 9475 bug-free, 2525 `[BUG] Deadlock detected` | 0.23 s (11–12 min per 3000) | see below |

Logs: `scripts/tracy/out/rerun-*.log`. Race classes: `out/rerun-capture-classified.txt`; stack-address
subset: `out/rerun-stackraces.log`.

Server findings compared with the previous status:
* **`*** stack smashing detected ***`: gone** (0 in 12000 executions; previously every run aborted
  within 3–78 executions). Root cause and fix: `status/tracy-triage.md` (4f58438).
* **`m_netWriteCnt` (TracyWorker.cpp:2668/2670 vs :2855) and `NetBuffer` races: gone** (0 reports, no race
  involves Network thread 3). They were false positives from the same stale-waiter bug.
* **Relaxed `m_connected` race class: unchanged.** All 1120 race reports are main thread (T1) vs Exec
  thread (T2): 930 Exec write / main read, 190 main read / Exec write. About 280 distinct locations, each
  reported once per run. They are in `Worker::Write` / `FileWrite::WriteSmall` / `WriteTimeline*`,
  `DoPostponedWorkAll`, `ThreadCompress::Save`, `GetFrameCount/GetZoneCount/GetLastTime` (capture.cpp:159) on
  main, against the Exec thread's `Process*`, `NewZone`, `AppendLock`, `InsertMessageData`, `MemDataFree`
  and `Vector::Realloc` writes. 302 of them are on the Worker object on main's stack; the old logs had them
  too, so they are not new with the new pass. They have the same cause as before: `IsConnected()` is a
  relaxed load and the Exec thread's `m_connected = false` is a relaxed store, so nothing orders the
  Exec thread's writes before main's reads. This is C11-only unless shown otherwise.
* `[BUG] Deadlock detected`: unchanged class, still not triaged. Seen in 21% of executions
  (previously ~31% of printed executions).
* Full captures are now 4216/12000 (35%, previously ~3%). The rest take the "client already connected"
  path. Executions are therefore longer (0.23 s vs 0.017 s in the triage runs), bounded by the native
  client's real-time lifetime.

Tool problems 1 (getopt state), 2 (stack smash) and 3 (races on the mutex-protected counter) above are
**resolved** (93bbe49, 4f58438). No new tool crash, hang or suspected false positive.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* Item 4 (no summary on death): **FIXED (6919b54)**, same check as blink bug 3. Items 1-3 were fixed before. The 21% `Deadlock detected` reports are a program-triage item, not rechecked.
