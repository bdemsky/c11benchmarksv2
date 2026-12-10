# shadPS4 concurrency harnesses

Program: shadPS4 at commit `6e1902d9fd6176739b22c131e49d5584014f6fac`
(`/home/bdemsky/mc/benchmarks/src/shadps4`). All `file:line` references are into `src/` of that tree.

Each harness compiles the component's own source files from the program tree, unchanged, together
with `harness.cpp`, its stubs and `common/stub_common.cpp`. `common/stub_common.cpp` holds the
logging back-end (every log class is set to `Off`, so `LOG_*` does nothing) and the
`assert_fail_impl` / `unreachable_impl` back-ends, which print and `abort()`.
Stubs replace only dependencies unrelated to the concurrency: logging, configuration, emulated
hardware and guest memory, host audio devices, file system, GUI. No stub uses locks or atomics.
Harness assertions use a `CHECK` macro that prints and calls `abort()`. A run passes when it
exits 0.

Building (inside the container helper):

```
/home/bdemsky/mc/benchmarks/bin/dk <component>/build.sh      # -> <component>/harness
CXX=... CXXFLAGS=... <component>/build.sh                    # e.g. an instrumented copy
```

`CXX` defaults to `clang++-21`. `CXXFLAGS` is added to every compile and to the link, and `LDFLAGS`
to the link only. `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15` is passed by default
(override it with `GCC_INSTALL_DIR`). Sources are compiled with `-std=gnu++23 -O1 -g
-march=x86-64-v3` (the program builds with gnu++23 and x86-64-v3), and fmt is used header-only
(`-DFMT_HEADER_ONLY`, `externals/fmt`). Objects go to `<component>/obj/`.

Components in priority order, and what was done with each:

| # | component | result |
|---|-----------|--------|
| 1 | `src/core/libraries/kernel/threads/pthread.cpp` | harness `pthread/` |
| 2 | `src/core/libraries/audio/audioout.cpp` | harness `audioout/` |
| 3 | `src/core/libraries/font/font.cpp` | harness `font/` |
| 4 | `src/core/libraries/kernel/threads/mutex.cpp` | not done: three harnesses already written (see below) |
| 5 | `src/core/libraries/audio/sdl_audio_out.cpp` | not done: quota reached, and it needs a host audio device (see below) |
| 6 | `src/core/libraries/audio/openal_audio_out.cpp` | not done: quota reached, and it needs a host audio device (see below) |

---

## 1. `pthread/`: libkernel pthreads (`pthread.cpp`)

**Sources compiled from the tree:** `core/libraries/kernel/threads/pthread.cpp`,
`core/libraries/kernel/threads/exception.cpp`. `exception.cpp` contains the program's callers of
the `Pthread` signal-queue methods: `posix_pthread_kill`, `posix_sigwait` and `posix_pthread_sigmask`.

**What it does.** Three `std::thread`s run as guest threads. Each sets itself up the way
`RunThread` does for a new guest thread (`pthread.cpp:277-278`: `g_curthread = curthread;
g_curhostthread = curthread->GetHostContext();`) and then calls the guest exports:

* W (waiter): `posix_pthread_once` x2; `posix_pthread_sigmask(SIG_BLOCK, {SIGUSR1, SIGUSR2})`;
  `posix_sigwait({SIGUSR1, SIGUSR2})` x4; `posix_pthread_self`.
* P1: `posix_pthread_once`; `posix_pthread_kill(W, SIGUSR1)` x2; `posix_pthread_once`.
* P2: `posix_pthread_once`; `posix_pthread_kill(W, SIGUSR2)`; `posix_pthread_kill(W, SIGUSR1)`;
  `posix_pthread_once`.

pthread.cpp code reached: `posix_pthread_once` (`pthread.cpp:473`), `posix_pthread_self` (`:457`),
and through their callers `Pthread::QueueSignal` (from `exception.cpp:554`), `IsSignalBlocked`
(`exception.cpp:556`), `FindPendingSignal` / `ConsumeSignal` (`exception.cpp:521,523`),
`GetGuestSigmask` / `SetGuestSigmask` / `HasDeliverableSignal` (`exception.cpp:415-461`), plus
`HasPendingSignal`, `WakeForSignal` and `Pthread::GetHostContext`.

**Program usage mirrored.** Games call these functions through their libkernel imports
(`RegisterThread`, `pthread.cpp:1503ff`: `pthread_once` is exported at `:1513`, `:1538` and `:1562`;
`RegisterException`, `exception.cpp:649ff`, exports `pthread_kill`, `sigwait` and `pthread_sigmask` at
`:663-668`). Block-then-`sigwait` in one thread with `pthread_kill` from other threads is the use
those exports are for.

**Assertions and their source.**

| assertion | contract |
|-----------|----------|
| every `posix_pthread_once` returns 0, and afterwards the init routine has run exactly once and its (non-atomic) writes are visible | POSIX `pthread_once`, which `posix_pthread_once` implements (exported as `pthread_once` / `scePthreadOnce`, `pthread.cpp:1513,1562`): the routine runs once, and no call returns before it has completed |
| `posix_pthread_sigmask` returns `ORBIS_OK`, and the old mask it returns does not contain the two signals | POSIX `pthread_sigmask` (`oset` receives the previous mask). The thread's mask starts empty |
| `posix_pthread_kill` returns `ORBIS_OK` | valid thread and signal number (`exception.cpp:549-560`) |
| `posix_sigwait` returns `ORBIS_OK` and a signal in the waited set | POSIX `sigwait` |
| after join, W received SIGUSR1 3 times and SIGUSR2 once, i.e. one delivery per `pthread_kill` | per-signal pending *counts* (`pending_signal_counts`) incremented by `QueueSignal` and decremented once per `ConsumeSignal` (names and `exception.cpp:521-526`) |
| after join, `!W->HasPendingSignal()` | follows from the previous row: every queued signal was consumed |
| `posix_pthread_self()` is the calling thread's record | function name / POSIX |

**Stubs** (`pthread/stubs.cpp`, `pthread/stub_memory.cpp`):
* `thread_state.cpp` is replaced. Its `ThreadState` constructor reserves guest address space
  through the emulated memory manager. `GetHostThreadContext` keeps the program's fast path
  (`g_curthread` / `g_curhostthread`). For other threads it looks the record up in a fixed table
  that main fills before starting any thread and never changes. The program uses
  `ThreadState::host_contexts`, filled at thread-record allocation, also before other threads can
  name the thread. The other `ThreadState` methods abort if called.
* These abort if reached (thread creation and exit, and paths the harness does not use):
  `Core::NativeThread`, `InitializeTLS`, `MemoryManager`, `DebugState`, `_runOnAnotherStack`, the
  affinity functions and `_thread_cleanupspecific`. `__Error` / `SetPosixErrno` use a thread-local
  errno. `ErrnoToSceKernelError` uses the same mapping as `kernel.cpp:108`.
* Harness artefact: the guest threads have no `native_thr`, so if a `pthread_kill` reaches
  `WakeForSignal` before W blocks the signals, the call returns at `pthread.cpp:1029` instead of
  sending a host SIGUSR1. The signal is queued either way.

**Native results:** 1000 sequential runs, 0 failures; another 2000 sequential runs, 0 failures; 4x500
runs in parallel under load, 0 failures.

---

## 2. `audioout/`: sceAudioOut (`audioout.cpp`)

**Sources compiled from the tree:** `core/libraries/audio/audioout.cpp`,
`core/libraries/audio/audioout_mastering.cpp`.

**What it does.**
* main does what the HLE loader does: `RegisterLib(module)` (`audioout.cpp:1554` creates the libkernel
  import table), then it resolves the import entries and sets `imports_bound`, as
  `core/kernel/dynlib_hle.cpp:249-264` does. Then it calls `sceAudioOutInit()` (`:377`) once, as at
  game start-up.
* T1 (game "SFX" thread): `sceAudioOutOpen(SYSTEM, MAIN, 0, 256, 48000, S16Stereo)` (`:395`);
  `sceAudioOutOutput` x3 with distinct buffers (`:804`), and after the first one
  `sceAudioOutSetVolume(h, 0x3, {16384, 16384})` (`:971`); `sceAudioOutOutput(h, NULL)`;
  `sceAudioOutGetPortState` (`:701`); `sceAudioOutClose` (`:652`).
* T2 (game "BGM" thread): the same on a BGM port: `sceAudioOutOutput` x3,
  `sceAudioOutGetLastOutputTime` (`:662`), `sceAudioOutOutput(h, NULL)`, `sceAudioOutClose`.
* T3 (emulator IPC thread): `Libraries::AudioOut::AdjustVol()` x2 (`:200`). This is the internal
  API that `core/ipc/ipc.cpp:158` calls from the IPC thread on `ADJUST_VOLUME`.
* Each `sceAudioOutOpen` starts the library's own output thread (`AudioOutputThread`, `:320`)
  through the imported `posix_pthread_create`. `sceAudioOutClose` stops it and joins it. So the
  program adds two threads to the three that the harness creates.

**Assertions and their source.**

| assertion | contract |
|-----------|----------|
| `sceAudioOutInit` returns `ORBIS_OK` | first initialisation |
| `sceAudioOutOpen` returns a handle >= 0, and the two handles differ | returns a port handle or a negative error (`:395-575`). Each open allocates its own port |
| `sceAudioOutOutput(h, buf)` returns 256 (frames per buffer) | returns `samples_sent = port->buffer_frames` for a non-NULL buffer (`:856-861`) |
| `sceAudioOutOutput(h, NULL)` returns 0 | NULL submits nothing and only waits for the previous buffer to drain (`:846`, log text "closed while waiting for drain" at `:850`) |
| `SetVolume`, `GetPortState`, `GetLastOutputTime` and `Close` return `ORBIS_OK` | valid open handle and arguments |
| after join, the device (backend) of each port received exactly 3 buffers, in submission order, each one complete and unmodified | `PortBackend::Output` "Guaranteed to be called ... with size equal to port buffer size" (`audioout_backend.h:19-21`). Output blocks until the previous buffer has drained (`:846`), and the final NULL Output waits for the last one. The volumes are equal on both channels and mastering is not initialised, so the library applies no gain (`ApplyChannelBalance` returns early, `:226-227`; `ApplyMastering` is inactive) |
| the backend's last volume for channels 0/1 of the MAIN port is 16384 | `sceAudioOutSetVolume` stores the volume and passes it to `port->impl->SetVolume` (`:1036-1044`). `AdjustVol` re-applies `port->volume` |

**Stubs** (`audioout/stubs.cpp`):
* Host audio device: `SDLAudioOut::Open` returns a recording `PortBackend` (the device is emulated
  hardware). `OpenALAudioOut::Open` aborts.
* libkernel imports `pthread_attr_init/setstack/destroy`, `pthread_create` and `pthread_join`:
  `pthread_create` runs the guest entry on one host `std::thread`, as the emulator's libkernel does
  on a host thread. `pthread_join` joins it. The creating thread is also the one that joins
  (open/close in the same game thread), so the record is `thread_local`.
* `Common::AccurateTimer` paces the output thread to wall-clock time. In the stub it does not
  sleep: `End()` yields.
* Configuration: `EmulatorSettingsImpl` defaults to the SDL backend and is created by main before
  any thread starts. `UserSettings` aborts if reached (per-user ports are not used).
* `AllocateSystemStack`/`FreeSystemStack` call `malloc`/`free`, `GetGuestProcessTime` returns a
  constant, and thread naming does nothing.

Note: the library's output thread loops until `sceAudioOutClose` asks it to stop. Its number of
iterations is decided by the scheduler. That loop is the program's own code, not the harness's.

**Native results:** 2 x 1000 sequential runs (default build), 0 failures; one run of an `-O2` build
passes; 4x500 runs in parallel under load, 0 failures.

---

## 3. `font/`: libSceFont (`font.cpp`)

**Sources compiled from the tree:** `core/libraries/font/font.cpp`, `font_internal.cpp`, `fontft.cpp`,
`fontft_internal.cpp`. It links against the program's vendored FreeType and zlib, taken prebuilt
from `build-native` by default (override with `FREETYPE_LIB` / `ZLIB_LIB`). The fonts are
`src/imgui/renderer/fonts/NotoSans-Medium.ttf` and `NotoSans-Light.ttf` from the program tree,
embedded with `#embed`.

**What it does** (the game-side sequence for in-memory fonts):
* main: `RegisterLib(module)` (`font.cpp:7368`) and the import binding;
  `sceFontMemoryInit` (`:2667`) with game-supplied allocator callbacks (malloc/free);
  `sceFontCreateLibrary(&mem, sceFontSelectLibraryFt(0), &lib)` (`:957`, `fontft.cpp:109`);
  `sceFontSupportExternalFonts(lib, 4, 0x52)` (`:6588`). `0x52` sets every format bit that
  `LibrarySupportStub` tests (`fontft_internal.cpp:2912ff`).
* T1 and T2 open the *same* font memory on the shared library, and T3 opens a *different* font.
  Each thread then calls `sceFontOpenFontMemory` (`:3629`), `sceFontSetScalePixel(32, 32)`
  (`:5853`), `sceFontGetHorizontalLayout` (`:1884`), and `sceFontGetCharGlyphMetrics` (`:1736`)
  for `'A'`, `'g'`, `'1'`.
* main, after join: opens each font once more, single-threaded, and repeats the same queries as a
  reference.

`sceFontOpenFontMemory` takes the library lock, the external-font context lock, the per-entry
lock and the font-list lock (atomic compare-and-swap spin locks over guest memory, `:3660-3990`).
T1 and T2 share one context entry (same address), and T3 uses another.

**Assertions and their source.**

| assertion | contract |
|-----------|----------|
| every call returns `ORBIS_OK`, and each open yields a non-null handle | API return convention (`font_error.h`). Open writes the new handle to `*pFontHandle` (`:3629-3870`) |
| the three handles opened concurrently are distinct | each `sceFontOpenFontMemory` call with `*pFontHandle == NULL` allocates a new handle (`:3711-3723`) |
| layout and glyph metrics obtained concurrently are identical to those of a single-threaded open of the same font at the same scale | the metrics are a function of font data, code point and scale (`font.h:37-39`: codepoints are resolved through the FreeType charmaps). Sharing a library must not change results |
| `'A'` has a positive horizontal advance at 32 px | a visible glyph advances the pen |

**Stubs** (`font/stubs.cpp`): guest file system (`MntPoints`) and `EmulatorSettings` font dir abort
if reached (they are only used for firmware system fonts, which are not used here). The imgui
built-in fallback font blobs are empty. `QueueNotification` (GUI) does nothing.
`Core::SleepGuestHost`, the wall-clock back-off inside the library's spin loops, yields. The
`sceKernelGetCompiledSdkVersion` import returns `0x4500000`, as `tests/stubs/kernel_stub.cpp` does.

**Native results:** 2 x 1000 sequential runs (default build), 0 failures; one run of an `-O2` build
passes; 4x500 runs in parallel under load, 0 failures.

---

## Components without a harness

* `src/core/libraries/kernel/threads/mutex.cpp`: not done because the three-harness quota was
  reached with higher-priority components. It *could* be driven from host code the same way as
  the pthread harness (per-thread `g_curthread`, `posix_pthread_mutex_*`).
* `src/core/libraries/audio/sdl_audio_out.cpp`: not reached (quota). It also cannot be driven
  without hardware: each port opens an SDL3 audio device stream (`SDL_OpenAudioDeviceStream`) and is
  fed by SDL's audio thread, so it needs a host audio device or SDL audio subsystem.
* `src/core/libraries/audio/openal_audio_out.cpp`: not reached (quota). It also needs a host audio
  device: it opens an OpenAL device and context through `openal_manager.h`.

## Native results summary

| harness | runs | failures |
|---------|------|----------|
| pthread | 1000 + 2000 sequential, 2000 parallel (4x500) | 0 |
| audioout | 2 x 1000 sequential, 2000 parallel (4x500) | 0 |
| font | 2 x 1000 sequential, 2000 parallel (4x500) | 0 |

No harness failed natively, so there are no program failures to report.
