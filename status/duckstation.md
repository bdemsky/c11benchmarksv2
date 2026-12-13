# L9 DuckStation (stenzek/duckstation) — bring-up status

* Pinned SHA: `9b7724568c95569128f59ff16a95f2b49c0a1777` (shallow fetch) in `src/duckstation`.
* Tool: `lib-next`, set through `C11TESTER_DIR`/`CDSPASS_PLUGIN` in the build script and
  `LD_LIBRARY_PATH` at run time; every run log starts with the `ldd` line showing
  `lib-next/libmodel.so`. Two rounds: **r1** with libmodel 0617f6d + CDSPass 2887a9e (logs
  `logs/r1209*`), **r2** (current) after the lead replaced lib-next at 14:00/14:32 with libmodel
  304a33d + CDSPass 5a65185; c11 and c11rel were cleaned and rebuilt (md5s in
  `logs/lib-next-md5-r2.txt`, build logs `logs/build-c11*-r2.txt`) and all runs repeated (`logs/r2/`).
* Top atomic files (CSV `top_atomic_files`, protocol targets = first 3):
  `core/cdrom_async_reader.cpp` (CDROMAsyncReader), `util/media_capture.cpp` (MediaCaptureBase),
  `util/http_downloader.cpp` (HTTPDownloader); then `core/video_thread.cpp`. By S alone the order is
  cdrom_async_reader, video_thread, media_capture, **core_audio_stream** (34).
* Status: **builds (native and instrumented) and runs.** No existing test exercises the three
  target components with threads, so the protocol targets need option (b) harnesses (not written,
  see below). What runs now is option (a) on the nearest components that have threaded tests:
  CoreAudioStream (S rank 4) and DuckStation's own threading primitives (`common/threading.cpp`).
  r2: **F1** (CoreAudioStream `ThreadedControlCalls` sees 1 bad output frame in 2 of 3000
  executions; never natively), no races. Tool problems: T1 (gettid, fixed in 304a33d), T2
  (gnutls ctor rwlock, fixed in 0adcea7), T3 (new in 0adcea7: rwlock try-lock "deadlock", open).
  r4 (libmodel 0adcea7, 21:00, no rebuild needed, plugin unchanged): TOMI 3000 + TCC 3000 (0 F1),
  6 common tests × 500 clean; the 2 SharedMutex tests are buggy in 500/500 executions (T3).

## Build (scripts in `scripts/duckstation/`)

```
bin/dk scripts/duckstation/build.sh native util-tests core-tests common-tests
bin/dk scripts/duckstation/build.sh c11    util-tests core-tests common-tests
bin/dk scripts/duckstation/build.sh c11rel util-tests common-tests     # see T1
```
`build.sh` (rerunnable; `JOBS` default 6) = CMake/Ninja, `-DCMAKE_BUILD_TYPE=Debug` with
`-g -O1` (c11rel: `Release`, `-g -O1 -DNDEBUG`), `-DBUILD_TESTS=ON -DENABLE_VULKAN=OFF
-DENABLE_OPENGL=OFF`, compilers `bin/cc`/`bin/c++` (c11, c11rel) or clang-21 (native). Only the
test targets are built (GUI/Qt app not built; Qt is only found at configure time).
Dependencies and workarounds:
* Prebuilt dependency pack (what the project's build expects): `deps-linux-x64.tar.xz` from
  github.com/duckstation/dependencies release `release-20261125`, sha256 matches
  `dep/PREBUILT-SHA256SUMS`; copy in `deps/duckstation/`, extracted to `dep/prebuilt/linux-x64`.
  It contains Qt 6.12.1, SDL3, zstd, png, freetype, etc., all native (uninstrumented). The pin
  requires Qt **6.12.1** (`find_package(Qt6 6.12.1 ... NO_DEFAULT_PATH PATHS ${DEPS_PATH})`), so
  `deps/qt612` (6.12.0) is not used; the test targets do not link Qt.
* `extra-cmake-modules` missing in the image (configure needs `ECM` for Wayland): v6.20.0 from
  invent.kde.org installed into `deps/duckstation/ecm`, `-DECM_DIR=...`. (apt: `extra-cmake-modules`)
* `xcb/xkb.h` missing (apt: `libxcb-xkb-dev`; the runtime lib is installed): header from the
  Ubuntu .deb (`apt-get download libxcb-xkb-dev`) in `deps/duckstation/xcbxkb/inc`, plus
  symlinks to the container's other xcb headers and to `libxcb-xkb.so.1`.
* `-Wl,--as-needed` (tool problem T2): drops the unused `libcurl.so.4` from `util-tests`.
  `core-tests` really uses curl (http_downloader is linked in), so it still loads libgnutls and
  cannot run under C11Tester; it is not part of the workload (its threaded code is off in tests:
  `VideoThread::CreateNullBackendForTests` sets `use_thread=false`, CDROM tests use readahead 0).
* No `C11TESTER_PLAIN_SKIP` / `C11TESTER_NATIVE`.
* Logs: `logs/build-native.txt`, `logs/build-c11.txt`, `logs/build-c11rel.txt`.

## Workload (protocol option (a), sizes reduced only)

`scripts/duckstation/reduce_sizes.sh` (diff `reduce_sizes.diff`) changes counts only:
* `util-tests/core_audio_stream_tests.cpp`: `ThreadedOutputMatchesInput` TOTAL_FRAMES 2^21 → 2^12 (the Off-mode ring is 50 ms = ~2.2k frames, so it still wraps);
  `ThreadedControlCalls` 2000 → 100 iterations.
* `common-tests/threading_tests.cpp`: NUM_THREADS 4 → 2, NUM_INCREMENTS 10000 → 50.

Run: `scripts/duckstation/run.sh c11|c11rel|native BIN 'Suite.Case' EXECS TIMEOUT` (runs in
`scripts/duckstation/dkm` = bin/dk with a 16 GB memory cap, `-v1 -x<EXECS>`). Batches:
`run_all.sh` (r1: `logs/r1209/`; r2: `L=logs/r2 NC=500 ./run_all.sh`), `run_rel.sh` (r1 only, `logs/r1209rel/`).

**r2 (current tool, libmodel 304a33d):**

| Component | gtest case | execs | instr. ms/exec | native ms/run (test) | result |
|---|---|---|---|---|---|
| CoreAudioStream SPSC ring | CoreAudioStreamTest.ThreadedOutputMatchesInput | 1000 | 15 | 20 (2) | 1000 complete, 0 reports |
| CoreAudioStream + output thread | CoreAudioStreamTest.ThreadedControlCalls | 1000 + 2000 | 124 / 98 | 61 (25) | all complete; **F1: test assertion fails in 1/1000 and 1/2000** |
| Threading::Mutex | ThreadingMutex.TryLock / .MutualExclusion | 500 + 500 | 17 / 21 | <10 | all complete, 0 reports (T1 gone) |
| Threading::ConditionVariable | ...NotifyOneAndPredicateWait / ...NotifyAll | 500 + 500 | 18 / 20 | <10 | all complete, 0 reports (T1 gone) |
| Threading::SharedMutex | ThreadingSharedMutex.TryLock / .MutualExclusion | 500 + 500 | 18 / 22 | <10 | all complete, 0 reports |
| Threading::SharedLockGuard | ThreadingSharedLockGuard.LocksSharedAndUnlocksOnDestruction | 500 | 16 | <10 | all complete, 0 reports |
| KernelSemaphore | ThreadingKernelSemaphore.PostWaitAndTryWait | 500 | 18 | <10 | all complete, 0 reports |

**r1 (libmodel 0617f6d; kept for the change log):**

| Component | gtest case | build | execs | instr. ms/exec | native ms/run (test) | result |
|---|---|---|---|---|---|---|
| CoreAudioStream SPSC ring | CoreAudioStreamTest.ThreadedOutputMatchesInput | c11 | 1000 | 22 | 20 (2) | 1000 complete, 0 reports |
| CoreAudioStream + output thread | CoreAudioStreamTest.ThreadedControlCalls | c11 | 1000 | 194 | 61 (25) | 1000 complete, 0 reports |
| Threading::SharedMutex | ThreadingSharedMutex.TryLock / .MutualExclusion | c11 | 200 + 200 | 34 / 44 | <10 | all complete, 0 reports |
| Threading::SharedLockGuard | ThreadingSharedLockGuard.LocksSharedAndUnlocksOnDestruction | c11 | 200 | 32 | <10 | 200 complete, 0 reports |
| KernelSemaphore | ThreadingKernelSemaphore.PostWaitAndTryWait | c11 | 200 | 31 | <10 | 200 complete, 0 reports |
| Threading::Mutex | ThreadingMutex.TryLock / .MutualExclusion | c11 | 200 + 200 | 26 / 35 | <10 | **all 400 abort: T1 (tool)** |
| Threading::ConditionVariable | ...NotifyOneAndPredicateWait / ...NotifyAll | c11 | 200 + 200 | 26 / 33 | <10 | 107 and 141 abort: T1 (tool) |
| Threading::Mutex | ThreadingMutex.TryLock / .MutualExclusion | c11rel | 500 + 500 | 18 / 20 | <10 | all complete, 0 reports |
| Threading::ConditionVariable | ...NotifyOneAndPredicateWait / ...NotifyAll | c11rel | 500 + 500 | 20 / 26 | <10 | all complete, 0 reports |

Native times are whole-process wall clock (`run.sh native`, includes startup); the gtest time is
in parentheses. Instrumented ms/exec = total wall / executions. Race detection was checked to
work with lib-next (`repro/race_sanity.cc`: plain write/write race reported).

Findings (program), as reported:
* **F1 (r2, unclassified).** `CoreAudioStreamTest.ThreadedControlCalls` fails its own check
  `EXPECT_EQ(bad_frames + output->GetBadFrameCount(), 0u)` (core_audio_stream_tests.cpp:931,
  "Which is: 1") in execution 497 of 1000 (SCOPED_TRACE `wait_on_stop` = false) and in 1 of a
  further 2000 executions (`wait_on_stop` = true). A bad frame is an output frame from the
  callback thread with `|left + right| > 2` or `|left| > MAX_AMPLITUDE`, i.e. not produced by the
  test's sine input. The tool counts these executions as complete (gtest returns normally), so the
  totals line says 0 buggy; grep the log for `Failure`. Native (same reduced sizes): 0 failures in
  500 runs. r1 (old libmodel) had 0/1000. No data race is reported with it. Not triaged (could be
  a C11-only ordering between the core thread's control calls (`SetNominalRate`, `SetPaused`,
  `EmptyStretchBuffers`, re-`Create`) and the output callback, or a tool artifact).
  Repro: `scripts/duckstation/run.sh c11 util-tests CoreAudioStreamTest.ThreadedControlCalls 2000 3600`
  (logs `logs/r2/tcc.txt` exec 497, `logs/r2/tcc-2000.txt`).
  r3: after the lead replaced libmodel again (daf74de, "virtual clock"; plugin unchanged, so no
  rebuild), 3000 more executions gave **0** failures (`logs/r3/tcc-3000.txt`, 98 ms/exec). So F1
  is rare (2/3000 with 304a33d, 0/3000 with daf74de); whether the new clock changes the schedules
  that reach it is open.
* Otherwise 0 data races, 0 deadlocks in r1 (5600 executions) and r2 (9000 executions).
* r4 (libmodel 0adcea7, md5 1355c1e8…, logs `logs/r4/`): TOMI 3000 executions (12 ms each), TCC 3000
  (112 ms each) with **0** F1 failures, common tests Mutex ×2, ConditionVariable ×2,
  KernelSemaphore × 500 each clean (15 ms each). `ThreadingSharedMutex.TryLock` and
  `ThreadingSharedLockGuard.LocksSharedAndUnlocksOnDestruction` report `[BUG] Deadlock detected`
  in 500/500 executions: tool problem T3 (both passed 500/500 in r2 and r3).
  `ThreadingSharedMutex.MutualExclusion` is clean. F1 totals: 2 of 9000 executions over r2–r4.

## Protocol targets without an existing test (option (b) needed; not written)

* `core/cdrom_async_reader.cpp` (CDROMAsyncReader, SPSC sector ring + worker thread): no test
  starts the worker (`ProcessStartup` is only called from System startup; `CDROMControllerTest`
  sets `cdrom_readahead_sectors = 0`). A harness would: `ProcessStartup()`,
  `SetReadaheadSectors(2..4)`, `SetMedia(<in-memory CDImage, e.g. like cdrom_tests' TestDiscImage>)`,
  `QueueReadSector`/`WaitForReadToComplete`/`GetSectorBuffer` from the core thread for a handful of
  LBAs (sequential and a seek), check sector contents against the image, then `RemoveMedia` and
  `ProcessShutdown`. 2 threads.
* `util/media_capture.cpp` (MediaCaptureBase encoder thread, frame/audio queues): no test; needs a
  backend (FFmpeg libs, not in the image or prebuilt pack: only headers in `dep/ffmpeg`) or a stub
  backend subclass; harness: deliver a few video/audio frames from the core thread while the
  encoder thread drains, then end capture.
* `util/http_downloader.cpp` (HTTPDownloader request list): no test; needs a stub backend subclass
  (no network); harness: `CreateRequest` from 2 threads + `PollRequests`/`WaitForAllRequests`.
* (4th) `core/video_thread.cpp`: the only test use is the threadless null backend.
* Option (c) (whole program, `duckstation-regtest`) needs a PS1 BIOS and a disc image; not
  available.

## Tool problems

(In the commands, `B=/home/bdemsky/mc/benchmarks`.)

* **T1 `gettid()` is the same for all model threads (r1; fixed in libmodel 304a33d, commit
  7273248 "Give each model thread its own gettid": `repro/owner` 20/20 and the Mutex tests pass in r2).** With 0617f6d all model threads got the same
  `gettid()`/`syscall(SYS_gettid)` value. DuckStation's
  `Threading::Mutex` (THREADING_DEBUG_CHECKS, `DebugAssert`, on in Debug builds) records the
  owner's `gettid()` and asserts in `lock()`/`try_lock()` that the caller is not the owner, so every
  contended lock aborts (`[BUG] Abort`, threading.cpp:626/644). Not a program bug: the two
  threads are different. Repro `scripts/duckstation/repro/owner.cc` (2 threads, owner check +
  pthread mutex):
  ```
  cd scripts/duckstation/repro
  ../../../bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so $B/bin/c++ -O1 -g owner.cc -o owner
  ../dkm env LD_LIBRARY_PATH=$B/lib-next C11TESTER='-v1 -x20' ./owner     # both threads print the same tid; 10/20 abort
  ```
  Probably the same root cause as ClickHouse's T2 (libc++abi guard abort, shared TID).
  Workaround used: the `c11rel` build (Release: `DebugAssert` compiled out, `Assert` kept).
* **T3 (new with libmodel 0adcea7) rwlock try-lock sequence reported as deadlock.** The main
  thread holds a read lock (`pthread_rwlock_tryrdlock`); a new thread does `tryrdlock` (succeeds),
  `unlock`, `trywrlock` (should return EBUSY); the model reports `[BUG] Deadlock detected` in every
  execution (the program prints nothing after the join). With 304a33d/daf74de the DuckStation tests
  that do this passed.
  ```
  cd scripts/duckstation/repro
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so $B/bin/cc -O1 -g rw_trylock3.c -o rw_trylock3
  DK_MEM=2g ../dkm env LD_LIBRARY_PATH=$B/lib-next C11TESTER='-v1 -x2' ./rw_trylock3
  # -> 2 x "[BUG] Deadlock detected"; expected output "0 0 16 (expect 0 0 16)"
  ```
  (`rw_trylock2.c` is the test's full sequence; `rw_trylock.c`, only the write-locked phase, passes.)
* **T2 (fixed with libmodel 0adcea7: `ctor_main` and `curl_main` complete normally) run-away memory before `main` when libgnutls is loaded (still present with 304a33d).** An instrumented program that
  only *links* `libcurl.so.4` (which loads `libgnutls.so.30`) is OOM-killed in the first execution
  (16 GB in ~20 s; with no cap the first `util-tests` run reached 177 GB RSS before I killed it).
  gdb: gnutls's library constructor calls `pthread_rwlock_rdlock` on a global rwlock, which
  creates the model (`createModelIfNotExist`, pthread.cc:408), then `unlock`, then
  `pthread_rwlock_wrlock` on the same lock, which never succeeds: `rwlock_try_wr`
  (pthread.cc:382) keeps retrying the CAS and allocating ModelActions/ClockVectors until OOM.
  A plain program whose own constructor (or an uninstrumented `.so` constructor) does the same
  rdlock/unlock/wrlock runs fine (`repro/ctor_rwlock.c`, `repro/libctor.c`), so the trigger is
  specific to gnutls's context (maybe init order relative to libmodel). Smallest repro:
  ```
  cd scripts/duckstation/repro
  ../../../bin/dk ./build_ctor.sh                  # builds curl_main.c with bin/cc ... -lcurl
  DK_MEM=2g ../dkm env LD_LIBRARY_PATH=$B/lib-next C11TESTER='-v1 -x3' ./curl_main
  # -> "C11Tester: execution process 9 killed by signal 9; run aborted"
  ```
  gdb scripts: `repro/rw.gdb` (traces the rwlock calls), `repro/sample.gdb`. Workaround: link
  with `-Wl,--as-needed` where curl is unused (util-tests, common-tests).

## What remains

* Option (b) harnesses for CDROMAsyncReader, MediaCaptureBase, HTTPDownloader (separate session,
  as above).
* core-tests under C11Tester now that T2 is fixed (needs a c11 build of core-tests; not needed for
  the current workload; `-Wl,--as-needed` can stay).
* T3 fix in the tool, then rerun the 2 SharedMutex tests.
* Triage F1 (C11 trace of a failing execution).

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T3 (rwlock try-lock sequence → deadlock, TI-9): **FIXED (6919b54)**: `repro/rw_trylock3.c` 2/2 `0 0 16 (expect 0 0 16)`.
