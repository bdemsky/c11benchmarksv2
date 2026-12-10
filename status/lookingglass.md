# M1 Looking Glass (gnif/LookingGlass) — bring-up status

* Pinned SHA: `1b485305d9267207701d01adbe7907e90bfd6990`, `src/lookingglass`; submodules
  fetched with `git submodule update --init --recursive --depth 1` (LGMP, LGProtocol,
  PureSpice, cimgui/imgui, cimplot/implot, nanosvg, wayland-protocols).
* Scripts: `scripts/lookingglass/` — `build.sh native|c11`, `run_payload_gate.sh`,
  `repro/` (tool problems), `out/` (logs).

## Targets

Top atomic files (CSV): `client/src/main.c`, `client/src/audio.c`,
`client/audiodevs/PipeWire/pipewire.c` (`idd/LGIdd/.../CFrameHub.cpp` is Windows-only
X-PLAT code; then `usb_audio.c`, `app.c`). A whole-program run needs a Windows guest with
IVSHMEM (host side is Windows-only), so the component tier applies. The client has a large
unit-test suite in `client/tests/`, and two of its tests are multithreaded tests of the
top files, used unmodified (protocol option (a); no size reduction needed):

* `frame_timing_test.c` does `#define main lgClientMain` and `#include "../src/main.c"`.
  Case `payload-gate` (`testPayloadGate`) runs two threads (`holdPayload`, `changePayload`)
  against main.c's frame-payload gating. The other 14 cases are single-threaded.
* `audio_test.c` does `#include "../src/audio.c"`. Case `quiesce` (`testQuiesce`) runs a
  record-start callback thread and a provider-switch thread against audio.c's
  callback-quiescing logic (plus audio.c's own playback worker thread).
* `pipewire.c`: no test; it needs a running PipeWire daemon. Not covered (would need an
  option-(b) harness, or a PipeWire server in the container plus an audio workload).

## Build

Status: **partial — manual build of the two test binaries; the CMake build is blocked.**
`cmake -S client -DENABLE_TESTS=ON` fails because `pkg_check_modules(fuse3>=3.10)` is
required unconditionally (client/CMakeLists.txt:30). The image lacks **`libfuse3-dev`**.
`client/tests/CMakeLists.txt` also hard-requires **`weston`** and **GTest
(`libgtest-dev`)**, and the audio test needs `libsamplerate0-dev`, which is present.
`scripts/lookingglass/build.sh` therefore compiles exactly the sources of the CMake targets
`frame-timing-tests` and `audio-tests`: the test file + `lg_common` (common/src/*.c) +
`lg_common_platform` (common/src/platform/linux/*.c), with the client's flags
(`-std=gnu11 -g -O2 -ffast-math -march=native -ffunction-sections -fdata-sections`,
`-Wl,--gc-sections`, `-O1` for frame-timing as in its CMake target, defines `_GNU_SOURCE
ATOMIC_LOCKING GL_GLEXT_PROTOTYPES CIMGUI_DEFINE_ENUMS_AND_STRUCTS=1`, `ENABLE_AUDIO` for
the audio test). It also writes the CMake-generated `dynamic/*.h` headers for the default
configuration and a `version.c`. `ENABLE_BACKTRACE` (libunwind+libdw) is left off.
Instrumentation exceptions: none. All 15 frame-timing cases and all 10 audio cases pass
natively.

## Runs

| test | executions | result | time/exec | native |
|---|---|---|---|---|
| `frame-timing-tests payload-gate` (main.c) | 3000 (10 invocations × 300) | 3000 bug-free, **0 races**, no assertion failures | 12 ms (3.7 s / 300) | 12 ms/run |
| `audio-tests quiesce` (audio.c) | 0 complete | **hangs in execution 1** (tool gap, see below) | — | passes in < 0.1 s |

`run_payload_gate.sh 10 300`: the test arms a 5 s `alarm()` watchdog before its first
thread, and a single invocation with `-x1000` dies with SIGALRM after 5 s (rc 142, no
summary; tool problem 2). So runs are split into invocations of under 5 s each.

## Findings

None: 0 data races, 0 assertion failures in 3000 executions of `payload-gate`. The
audio.c test could not be run.

## C11Tester tool problems

1. **POSIX semaphores are not modelled** (`sem_init/sem_wait/sem_timedwait/sem_post`).
   A thread that calls `sem_wait` blocks in the real futex while it holds the model's
   turn, so no other thread runs again: the execution hangs for good. audio.c uses
   semaphores for its playback/feedback workers (`audio.c:1051, 4304, 4362`), so
   `audio-tests quiesce` hangs in execution 1 (gdb: `playbackThread` in `sem_wait` at
   audio.c:4304; the other thread is parked in `finalize_helper_thread`).
   Minimal repro: `scripts/lookingglass/repro/sem.c` (waiter sets an atomic flag then
   `sem_wait`s; main spins on the flag, then `sem_post`s):
   `dk cc -g sem.c -o sem && C11TESTER=-x10 dk ./sem` → hangs (natively prints `ok`).
   Also: `timeout -s KILL` on the program does not end the run, because the forked
   execution process survives its parent and keeps the output pipe open. Use
   `docker kill`.
2. **A pending `alarm()` spans all executions.** A watchdog `alarm(N)` armed before the
   first pthread_create keeps counting across C11Tester's executions and SIGALRM kills
   the run (no summary) once the *total* time exceeds N.
   Repro: `scripts/lookingglass/repro/alarm.c` (`alarm(1)` + a thread + 10 ms of work per
   execution): `C11TESTER=-x300 dk ./alarm` → rc 142 after ~1 s. Suggested fix: save and
   re-arm (or cancel) the process timers around each execution, or intercept `alarm`.

## What remains

* Install `libfuse3-dev` (and `weston`, `libgtest-dev` for the test directory) in the
  image to use the project's CMake build. That would also give the real client binary
  with the `Test` transport (`client/transports/Test`) and the render tests, a possible
  whole-client workload (needs EGL/GL under weston headless; mesa threads would be
  uninstrumented).
* audio.c: blocked until semaphores are supported by C11Tester (or until the
  playback/feedback workers could use another primitive, which is not allowed).
* pipewire.c: no existing test, needs a PipeWire daemon. Only option (b) remains.
* The 14 single-threaded frame-timing cases and 9 single-threaded audio cases were not
  run under C11Tester; they have no threads, so there is nothing to explore.

## Rerun 2026-12-09 (tool e142e53)

Tool: c11tester e142e53 (includes 94ae838 semaphores/futex, 5439a72 timers across
snapshot, 50d7da7, 4f58438/93bbe49, e142e53) and the rebuilt CDSPass plugin (escaping
stack-object stores now instrumented).

Rebuild (instrumented objects and both test binaries recompiled with the new pass;
native build unchanged):

    cd scripts/lookingglass && ./build.sh c11      # 4 s, rc 0; log out/build-c11-rerun.log

Runs (each one invocation, inside `bin/dk`, wrapped in `timeout -s KILL`; old logs moved to
`out/old-20261209/`):

    C11TESTER=-x3000 dk bash -c 'cd build-c11; time timeout -s KILL 500 ./audio-tests quiesce'
    C11TESTER=-x3000 dk bash -c 'cd build-c11; time timeout -s KILL 500 ./frame-timing-tests payload-gate'

| test | executions | result | time/exec | vs previous |
|---|---|---|---|---|
| `audio-tests quiesce` (audio.c) | 3000 (+1, +100 trial runs) | 3000 bug-free, **0 races**, no assertion failures | 2.6 ms (7.7 s / 3000) | **new**: previously hung in execution 1 (sem_wait); now runs |
| `frame-timing-tests payload-gate` (main.c) | 3000 in a single invocation | 3000 bug-free, **0 races**, no assertion failures | 12.9 ms (38.7 s / 3000) | unchanged (0 reports); the 5 s `alarm()` no longer kills the run, so the 10 × 300 split of `run_payload_gate.sh` is no longer needed |

Logs: `out/audio-x1.log`, `out/audio-x100.log`, `out/audio-x3000.log`,
`out/payload-gate-x3000.log`. Program output with `-v1 -x1` matches the native run.

Findings: none (no reports before, none now; nothing new, nothing gone).

Tool problems: both earlier ones are fixed. `repro/sem.c` (`-x10`) and `repro/alarm.c`
(`-x300`) now complete with all executions bug-free. No new crash, hang or suspected
false positive.

What remains: unchanged (CMake build blocked on libfuse3-dev/weston/GTest; pipewire.c
uncovered, option (b) only).
