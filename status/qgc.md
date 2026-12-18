# M10 QGroundControl: status

**Result (2026-12-09): Qt 6.12.0 and QGC now build, natively and instrumented, and
QGC's Qt Test suites run natively. Under C11Tester every run hangs: poll()/ppoll()
are not modelled (new tool problem T4), and every Qt or GLib event-loop thread
blocks in them. With a diagnostic shim that turns poll into the same yield loop
libmodel uses for epoll_wait, 29 single-execution runs gave:
* 9 that completed. Seven of them are small-suite runs with no reports; two are
  RecordingTest runs with T7 races, and one of those two failed a test assertion.
* 14 that ran away, using more than 32 GB in about 100 s (T5).
* 6 GStreamer-suite runs that hit the same segfault in `QObject::~QObject` (T8, suspected tool artifact).

The GStreamer suites also report races, all at hand-offs through uninstrumented
GLib/GStreamer, which are suspected false positives (T7).** No finding about QGC itself
yet.

**Second session (2026-12-09, unmerged tools wt-fix-pass + wt-fix-prim, no shim):** GLib 2.88.0
and GStreamer 1.28.2 core+base are now built instrumented (`deps/glib-c11`, `deps/gst-c11`).
That removes the T7 false races in the reproducers. It does not fix the Qt/GLib lost wakeup,
which is a libmodel problem with fd wakeups (T9). The GStreamer suites now hit a new libmodel
crash (T10). See "Instrumented GLib and GStreamer".

**Third session (2026-12-09 night, lib-next: libmodel 21f8ee0 + pass 5a65185):** T9 and T10 are
fixed. GLib and GStreamer were rebuilt with lib-next (no exclusions, no `CDS_EXTRA_FLAGS`). All
hand-off repros pass, and qthreadloop completes 10/10. **All 30 QGC smoke runs complete**
(no runaway, no `[BUG]`, 2–8 s each, at most 2.3 GB), and 10 of the 12 Recording/Pipeline runs
fail one test. Nine of those fail on a GStreamer critical (`gst_pad_peer_query: assertion 'GST_IS_QUERY
(query)' failed`). It comes from the host's rtpjitterbuffer, which waits on a GCond without a predicate
loop while libmodel produces spurious wakeups. Not classified. New tool problem T12: pipes to a
spawned process read EOF. See "Rerun with lib-next".

* Repo: mavlink/qgroundcontrol @ `b906647727f0c3934d3e0842987c980620dbfb1a` (shallow), in `src/qgc`.
* Top atomic files (CSV): `src/VideoManager/GStreamer/Pipeline/RecordingBranch.cc`,
  `.../HwBuffers/common/QGCRhiCapture.cc`, `src/Utilities/FileSystem/QGCFileWriter.cc`
  (then DecodingBranch.cc, StreamWatchdog.cc).
* Time spent: about 5.5 hours (the Qt and QGC builds took about 1.5 h of that), well inside the 2-day build box.

## Qt 6.12 from source (`deps/qt612/`)
* `scripts/qgc/qt-fetch.sh`: the submodule archives from download.qt.io, each checked
  against the published SHA-256 (mirrorbrain `.sha256`) and `md5sums.txt`
  (`deps/qt612/archives/sha256sums-6.12.0.txt`).
* **Version 6.12.0, not the latest 6.12.1.** I built 6.12.1 first. QGC then failed to compile:
  6.12.1 made the private `QHwVideoBuffer::format()` `final`, and QGC's `GstHwVideoBuffer`
  overrides it. QGC pins exactly 6.12.0 (`.github/build-config.json`; CMake asks for
  `6.12.0...6.12.0`), and that pin is what QGC's CI uses, so I rebuilt with 6.12.0.
* Modules: qtbase qtshadertools qtsvg qtimageformats qtdeclarative qtserialport qtwebsockets
  qthttpserver qtpositioning qtlocation qtsensors qtmultimedia qtspeech qtconnectivity
  qtquicktimeline qtquick3d qtgraphs qtscxml, plus qttools (linguist only; native only).
* `scripts/qgc/qt-build.sh native|c11 [module...]` holds the configure lines. Build with
  `bin/dk scripts/qgc/qt-build.sh native`, then the same with `c11`. It uses at most 8 jobs.
  The trees are in `deps/qt612/build/<variant>/<module>` and the logs in `deps/qt612/logs/`.
  * qtbase: `configure -prefix deps/qt612/<v> -release [-force-debug-info -qt-host-path deps/qt612/native] -opensource -confirm-license -nomake examples -nomake tests -no-pch -qt-harfbuzz -qt-sqlite -- -DCMAKE_C_COMPILER=… -DCMAKE_CXX_COMPILER=… -DBUILD_WITH_PCH=OFF`
  * other modules: `qt-configure-module <src> -- <same compilers> [-DQT_HOST_PATH=deps/qt612/native]`.
    qtquick3d sets `-DFEATURE_quick3d_assimp=OFF`. qtmultimedia sets
    `-DFEATURE_ffmpeg=OFF -DFEATURE_gstreamer=ON -DFEATURE_gstreamer_photography=OFF`.
* **native**: clang-21, uninstrumented. Build time 19 min at -j7.
* **c11**: every module built with `bin/cc`/`bin/c++`, so all of qtbase (QtCore atomics,
  QMutex, QWaitCondition, QThread, event dispatchers), QtQml, QtQuick, QtMultimedia
  (including its GStreamer plugin) and the rest are instrumented. Build time 22 min at -j7;
  the install is 1.9 GB with debug info. It is built as a "cross" build against
  `QT_HOST_PATH=deps/qt612/native`, so moc, rcc, qmlcachegen, qsb and the other tools are
  never instrumented.
  * **Instrumentation exception:** `C11TESTER_NATIVE='3rdparty/sqlite/sqlite3\.c$'`, which
    covers the bundled SQLite in the QSQLite plugin. CDSPass crashes the compiler on this
    file (tool problem T6). No other file needed an exception.
* Image gaps, worked around without changing the Dockerfile:
  * No `libxcb-*-dev` or `libxkbcommon-x11-dev`, so Qt has no xcb. Only the offscreen
    platform plugin is used, so this matters only for QGC's GLX bridge (see below).
  * No `gstreamer-play-1.0`, so QtMultimedia had no media backend at all and QGC's
    QVideoSink could not be created ("Not available"; 31/33 recording tests failed).
    Fix: `deps/gst-play-dev/` holds Ubuntu's `libgstreamer-plugins-extra1.0-{0,dev}`
    1.28.2-1ubuntu1.2. I fetched them with `apt-get download`; their SHA-256 matches the
    apt index. Extracted, `.pc` prefix rewritten. Apt package for the image:
    `libgstreamer-plugins-extra1.0-dev`.
  * The image has only GStreamer's coreelements, so every video test would skip.
    `deps/gst-host/` holds the needed plugin `.so` files, copied from the host's identical
    Ubuntu 26.04 packages (base/good/bad/ugly/libav 1.28.2), plus the two libs they need
    (see its README). Apt packages for the image: `gstreamer1.0-plugins-{base,good,bad,ugly}`,
    `gstreamer1.0-libav`.

## QGC build (`scripts/qgc/build.sh native|c11`, into `src/qgc/build-native` and `build-c11`)
`cmake -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_{C,CXX}_FLAGS_DEBUG="-g -O1" -DCMAKE_PREFIX_PATH=deps/qt612/<v> -DQGC_GST_ENABLE_GPU_PATHS=OFF -DQGC_BUILD_TESTING=ON -DQGC_ENABLE_WERROR=OFF -DQGC_ENABLE_FFMPEG_VIDEO=OFF -DQGC_BUILD_INSTALLER=OFF -DCPM_SOURCE_CACHE=deps/qgc-cpm -DPython3_EXECUTABLE=deps/qgc-pylib/python3 -DQGC_AUTO_PYTHON_VENV=OFF [c11: -DQT_HOST_PATH=deps/qt612/native]`
* Debug build type: MockLink, which the unit-test harness needs, is compiled only in Debug.
  I used -O1 instead of -O0 to keep instrumented runs affordable.
* `QGC_GST_ENABLE_GPU_PATHS=OFF`: the GLMemory path compiles a GLX bridge whenever the
  GStreamer x11 headers exist, and that bridge needs `QNativeInterface::QGLXContext` and
  `QX11Application`, which exist only in a Qt built with xcb. **As a result, top-atomic
  file #2 `QGCRhiCapture.cc` is not compiled.** Its only test (`GstHwBuffersRhiCaptureTest`)
  also needs OpenGL on an X display, and offscreen gives none.
* The code generators need Python with jinja2, lxml and defusedxml. QGC wants `uv`, which
  is not in the image. `deps/qgc-pylib/` holds PyPI wheels (SHA-256 checked) and a
  `python3` wrapper that sets PYTHONPATH.
* CPM fetched its sources into `deps/qgc-cpm`. Both builds finish with no source change to
  QGC. The instrumented binary is `src/qgc/build-c11/Debug/QGroundControl` (545 MB).

## Workload (protocol option (a): QGC's own Qt Test suites, unmodified, reduced by sharding)
Run with `scripts/qgc/run.sh native|c11 <Suite> [i/n] [timeout]`. It runs
`QGroundControl --unittest:<Suite> [--unittest-shard:i/n]` with `QT_QPA_PLATFORM=offscreen`,
`GST_PLUGIN_PATH=deps/gst-host/plugins` and `LD_LIBRARY_PATH=deps/gst-host/lib`.
"Reduced in size" means a shard: `--unittest-shard:i/n` runs every n-th test function,
starting at the i-th.

| Suite (target) | native result | native wall |
|---|---|---|
| StreamWatchdogTest (StreamWatchdog.cc) | 17 pass | 0.6 s |
| LogManagerTest (LogManager, which owns QGCFileWriter) | 8 pass | 0.6 s |
| GstVideoReceiverComponentsTest (Recording/DecodingBranch pieces) | 54 pass | 0.6 s |
| GstHwBuffersTest | 4 pass | 0.6 s |
| GstVideoReceiverRecordingTest (RecordingBranch) | 33 pass | 52 s; shard 13/24 (`_testStopRecordsFramesStillQueued`) 2.1 s, 1/24 4.8 s |
| GstVideoReceiverPipelineTest (Decoding/RecordingBranch) | 34 pass, 2 skip (no h265 encoder) | 29 s; shard 1/30 0.3 s |
| GstRecordingSinkTest | 7 pass, 3 fail (`_testRecordingSinkTagsFile` mkv/mov/mp4: unexpected log message, native, not investigated) | 1 s |

Logs: `scripts/qgc/logs/native-*.log`. No suite exercises QGCFileWriter's worker thread
directly. LogManager creates it, and it only writes if disk logging has a directory.

## Under C11Tester
`C11TESTER="-v1 -x<N>" scripts/qgc/run.sh c11 <Suite>`. Every QGC run starts the model at
the first `pthread_create`, which happens during QGCApplication start-up (QDBus, the GLib
`gmain` thread, the GStreamer pool). Each execution therefore replays the application
start-up plus the suite.

* **Without a shim: hangs in execution 1, every suite** (T4). The QDBusConnection thread is
  a QThread event loop. It sits in GLib's `ppoll` inside `QEventDispatcherGlib`, and the
  model never runs another thread again. No output and no CPU use.
* **With the diagnostic shim** (`QGC_PRELOAD=scripts/qgc/pollrepro/pollshim.so`, used by
  `scripts/qgc/c11-batch.sh` and `c11-campaign.sh`): the campaign runs each spec as
  separate `-x1` processes, with a memory guard that kills an execution above 32 GB.
  Each `-x1` run is one execution after the snapshot. With the shim, a runaway execution
  never ends, so `-x50` in one process is not usable. Summary in `scripts/qgc/logs/c11-summary.txt`,
  logs in `scripts/qgc/logs/rep<N>/` and `buggy-*.log`.

| Spec | runs | completed, no bug | runaway (killed at 32 GB, T5) | `[BUG]` | races reported | time of a completed execution (native) |
|---|---|---|---|---|---|---|
| StreamWatchdogTest | 5 | 2 (17/17 pass) | 3 | 0 | 0 | 41 s (0.6 s) |
| LogManagerTest | 5 | 2 (8/8 pass) | 3 | 0 | 0 | 38 s (0.6 s) |
| GstVideoReceiverComponentsTest | 5 | 2 (54/54 pass) | 3 | 0 | 0 | 73 s (0.6 s) |
| GstHwBuffersTest | 5 | 1 (4/4 pass) | 4 | 0 | 0 | 43 s (0.6 s) |
| GstVideoReceiverRecordingTest 13/24 (`_testStopRecordsFramesStillQueued`) | 5 | 2: 1 pass, 1 **test FAIL** `recorded >= queuedAtStop` (RecordingTest.cc:775) | 1 | 2 × segfault (T8) | 5–9 per run (T7) | 260–300 s (2.1 s) |
| GstVideoReceiverRecordingTest 1/24 (`_testDecoderFailureKeepsRecording`) | 2 | 0 | 0 | 2 × segfault (T8) | 2–4 (T7) | (4.8 s) |
| GstVideoReceiverPipelineTest 1/30 (`_testStreamingStatesAndDisplay`) | 2 | 0 | 0 | 2 × segfault (T8) | 1–2 (T7) | (0.3 s) |

  * The 13/24 assertion failure happened in 1 of 5 runs. A native `--unittest-stress:30` of
    the same shard passed 30/30 (`logs/native-Recording13of24-stress30.log`). The test waits
    on real time, and the execution ran under the shim, so the failure is unclassified.
* These shimmed numbers are not protocol results. The shim stands in for a missing tool
  feature. The lead should decide whether to model poll/ppoll in libmodel, then rerun.

## Tool problems
Earlier problems, rechecked against libmodel 693b7ec with the old repros (`scripts/qgc/gomprepro`, `qtrepro`):
* T1 (libgomp `pthread_getaffinity_np` crash): **fixed**. `gomp` completes 2/2.
* T2 (`pthread_clockjoin_np`): **fixed**. `clockjoin` completes 2/2.
* T3 (Qt QMutex/QWaitCondition raw futex hang): **fixed** for an instrumented Qt.
  `qtrepro/build612.sh` builds `qtmutex.612` and `qtmutex_std.612` against `deps/qt612/c11`.
  Both complete with `-x100`: 100/100 bug-free executions (0.8 s and 0.6 s; native 0.4 s).
  Against the *system* (uninstrumented) Qt 6.10, the mixed case still fails. `qtmutex`
  deadlocks in 4 of 5 executions. `qtmutex_std` reports races on the user's counter and
  aborts on `Q_ASSERT(d_ptr.loadRelaxed())`, because the inlined QBasicMutex fast path is
  instrumented and Qt's slow path is not. That is the known mixed-atomics limitation, and the
  instrumented Qt avoids it.

New problems:
* **T4: `poll`/`ppoll` (and likely `select`/`pselect`) are not intercepted, so any thread
  blocked in them blocks the whole model.** libmodel models only `epoll_wait` (epoll.cc).
  Qt's event dispatchers (GLib's and Qt's UNIX one, `qt_safe_poll`) and GLib's main loop
  wait in `ppoll`/`poll`, so every `QThread::exec()` thread hangs the run as soon as it goes
  idle.
  * Repro `scripts/qgc/pollrepro/poll.c`: the reader thread polls a pipe, and main writes
    after `usleep`. Build with `bin/dk scripts/qgc/pollrepro/build.sh`; run with
    `C11TESTER="-v1 -x20" bin/dk timeout -s KILL 30 ./poll`. It hangs (rc 124, 0 of 20
    executions). Natively it prints `got x`.
  * Qt-level repro `qthreadloop.cpp`: QThread start, msleep(1), quit, wait. It hangs in
    execution 1, 0 of 20.
* **T5: even with poll turned into epoll_wait-style yield polling, event-loop programs
  often spin forever and the action list grows without bound.**
  * `pollshim.c` copies epoll.cc's loop: real poll with timeout 0, `usleep(1)` while
    nothing is ready, and a finite timeout counted down one unit per retry. Use it as
    `LD_PRELOAD=$PWD/pollshim.so`.
  * `qthreadloop` with the shim: 6/10 complete with GLib's dispatcher, 0/10 with
    `QT_NO_GLIB=1`. Under gdb, 3/3 complete, so the outcome depends on timing.
    `qthreadloop_nosleep` (no msleep before quit) completes 10/10, three times over.
  * In QGC, about 2/3 of executions end with only GLib's `gmain` worker thread running.
    gdb shows `glib_worker_main → g_main_context_iteration → ppoll (shim) → usleep →
    nanosleep → ModelChecker::switch_thread`. The other OS threads are idle in
    `finalize_helper_thread`. RSS grows by about 300 MB/s, past 100 GB in 4.5 min in one
    run before I added the guard.
  * Each `usleep(1)` adds a THREAD_SLEEP action. If the other model threads never become
    enabled again (lost wake-up, or a wait on real time), the run never ends. Plain
    `sleepspin.c` (waiter loops on `usleep(1)`, main sleeps and then sets a flag) completes
    10/10 in all modes, so the problem needs Qt or GLib wake-ups (eventfd writes, raw
    futexes) in the mix. I did not reduce it further.
* **T6: CDSPass emits invalid IR ("Instruction does not dominate all uses") for
  `cds_volatile_load32`, and clang then crashes in the Greedy Register Allocator.**
  This happens on Qt's bundled sqlite3.c (fts5) at -O2, and also with
  `-cds-instrument-plain=false`. Plain clang-21 is fine, and so is bin/cc at -O1 or -O0.
  * `scripts/qgc/sqlitecrash/reduced.ll` (55 lines, from llvm-reduce) has a volatile load
    in a loop whose callee is inlined at O2.
  * Run `bin/dk scripts/qgc/sqlitecrash/repro.sh`. It shows `opt-21 -load-pass-plugin
    libCDSPass.so -passes='default<O2>' reduced.ll` failing the verifier, then the full-TU
    clang crash (`sqlite3_fts5.i.xz`, `pre.ll.xz`).
  * Workaround: `C11TESTER_NATIVE` for sqlite3.c.

## Findings about QGC
None that I can attribute to QGC. Every race reported in the GStreamer suites is at a hand-off
through uninstrumented GLib/GStreamer (T7):
* `GstTest::countBuffers` (GStreamerTestHelpers.cc:130): a relaxed `fetch_add` on a
  counter that the test thread initialised and a streaming thread increments;
* `GStreamer::sendEventAsync` (GStreamerHelpers.cc:131): a `PendingEvent` created on one
  thread and consumed in a `gst_object_call_async` pool thread;
* `QByteArray` / `std::shared_ptr<Gate>` copies in pad probes;
* reads inside libgstlibav and libgstreamer.

The segfaults are T8. The one test failure is unclassified (see above).

* **T7 (suspected false positives): hand-offs through uninstrumented GLib produce no
  happens-before edge.** GAsyncQueue, GThreadPool and GstPad streaming use GMutex/GCond,
  which are an atomic fast path in uninstrumented code. Only a futex *wait* creates an edge
  (sysfutex.cc), so an uncontended push-then-pop leaves none.
  * Repro `scripts/qgc/glibhb/asyncqueue.c`: main writes `it->a`, `it->b` and pushes `it`
    to a GAsyncQueue; the worker pops it and reads it. Build with
    `bin/dk scripts/qgc/glibhb/build.sh`; run with `C11TESTER="-v1 -x50" bin/dk ./asyncqueue`.
  * Result: 50/50 executions "bug-free", but it reports `Data race detected` on both
    fields (write in thread 1, read in thread 2). This explains every race in the GStreamer
    suites.
  * Possible fixes: model GLib's `g_mutex_*`/`g_cond_*`/`g_async_queue_*` (as is done for
    pthread), or instrument GLib.
  * **Update (second session): instrumenting GLib fixes it for GLib hand-offs.** With
    `deps/glib-c11/c11`, asyncqueue reports 0 races in 50/50 executions (the image's GLib: 2).
    GStreamer's own lock-free hand-offs (GstAtomicQueue under GstBus and buffer pools;
    inline `g_atomic_*` refcounts and flags) need GStreamer instrumented too:
    `scripts/qgc/gsthb/atomicqueue.c` reports 2 races with the image's libgstreamer and 0 with
    `deps/gst-c11/c11`. See "Instrumented GLib and GStreamer". The QGC GStreamer suites could
    not yet show whether any T7 races remain: the runs end in T10 or T9 first (see the smoke tests).
* **T8 (suspected tool artifact): an instrumented relaxed atomic load returns a pointer
  value never stored there.**
  * Seen in every GStreamer suite with the shim (6 runs: RecordingTest 13/24 and 1/24,
    PipelineTest 1/30): `[BUG] Segmentation fault at 0x100000011`, in
    `cds_atomic_load64 ← QObject::~QObject` (qobject.cpp:445, inlined
    `QObjectPrivate::isSignalConnected`: `cd->signalVector.loadRelaxed()` returned
    0x100000001, then `at(-1)` reads +0x10).
  * The object is `QGCQVideoSinkController` (QGCQVideoSinkController.cc:26), a child of
    `GstVideoReceiver`, destroyed by `~GstVideoReceiver` (GstVideoReceiver.cc:91) at the
    end of the test. In the PipelineTest run it is reached through another path.
  * Natively, 30/30 stress runs pass. The value looks like two int 1s, which suggests the
    load read a stale store from an earlier occupant of reused memory (heap reuse), or a store
    made by uninstrumented code. Logs: `scripts/qgc/logs/buggy-Recording13of24-rep{3,4}.log`.
  * Reproduce with the shim: `T=900 scripts/qgc/c11-batch.sh 1 GstVideoReceiverRecordingTest:1/24`
    (2/2). Not reduced further: it needs the shim, and the shim needs T4 fixed first.

## Instrumented GLib and GStreamer (2026-12-09, second session, unmerged tools)
Goal: remove T7 (no happens-before through GLib/GStreamer) and the GLib-dispatcher lost
wakeup by instrumenting the libraries. Smoke test only, on unmerged tools:
plugin `wt-fix-pass/build/libCDSPass.so`, runtime `wt-fix-prim/libmodel.so` (175e1dd,
which models poll/ppoll/select/epoll, so no shim). Qt and QGC were **not** rebuilt; they
are still the builds made with the old plugin and are only re-pointed at run time.

### Builds (scripts take the tool locations from the environment)
* **GLib 2.88.0** = the image's libglib2.0-0t64 2.88.0-1ubuntu0.1, which the image's and
  the host's GStreamer 1.28.2 and Qt link against. Tarball from download.gnome.org,
  SHA-256 `3546251ccbb3744d4bc4eb48354540e1f6200846572bab68e3a2b7b2b64dfd07`, which matches the
  published `glib-2.88.0.sha256sum`. `scripts/qgc/glib-build.sh native|c11` → `deps/glib-c11/{native,c11}`,
  meson, debugoptimized (-O2 -g), tests/installed_tests/docs/man/introspection/sysprof off,
  NLS off (no xgettext in the image; translations only), the GIO module dir is the prefix's own (no
  system GIO modules in an instrumented libgio). Each prefix has a `BUILD-INFO` (plugin and
  libmodel hashes and commits). 20 s native, 30 s instrumented at -j8.
  * Instrumented: all of libglib, libgobject, libgio, libgmodule, libgthread (and
    libgirepository). **No file needed `C11TESTER_NATIVE`.**
  * Configure results equal the native build except `G_HAVE_GROWING_STACK` (1 instead of 0),
    which no source uses. Cause: under libmodel a program's exit status is always 0, so
    meson's run-checks that expect failure "pass" (and a check's stdout carries libmodel's banner).
  * Built with plugin 3ca59e5 (sha256 `612a362e05a27efa…`). At 12:13 another session moved
    wt-fix-pass to 2887a9e (`b487892024b1953c…`), which emits `cds_spin_begin`/`cds_spin_end`;
    wt-fix-prim's libmodel lacks them (only wt-merge/wt-next/wt-review2 have them).
* **GStreamer 1.28.2 core + gst-plugins-base** (the version of the image's and host's
  packages, `deps/gst-host`). Tarballs from gstreamer.freedesktop.org, SHA-256
  `ce5cd44d4ffeafdcc3dddaa072b2179c0b7cb1abf4e6c5d18d4375f8a39fe491` (gstreamer) and
  `4db76b3619280037a4047de7d9dbb38613a4272dcc40efb333257124635a888d` (base), both match the published
  `.sha256sum`. `scripts/qgc/gst-build.sh native|c11` → `deps/gst-c11/{native,c11}`, against the
  GLib of the same variant. Built with plugin 2887a9e plus `CDS_EXTRA_FLAGS="-mllvm -cds-spin-assume=false"`,
  which stops it emitting the `cds_spin_*` calls wt-fix-prim lacks. Spin-assume marks only
  matter for `-g`, not for these randomized runs. **No file needed `C11TESTER_NATIVE`.**
  * QGC links only core and base libraries (gstreamer, base, check, app, video, audio, gl,
    pbutils, rtp, rtsp, sdp, tag, allocators). All of them except libgstgl now come from the instrumented
    build. Base is built with **`-Dgl=disabled`**, so libgstgl is the image's (uninstrumented):
    the image has no `wayland-protocols`, a libgstgl built here lacks the Wayland winsys, and
    Qt's GStreamer media plugin then fails to load (`undefined symbol
    gst_gl_display_wayland_new_with_display`, "No QtMultimedia backends found"). QGC's GL paths are off.
  * gst-plugins-good/bad/ugly/libav are **not** built: the suites need them only as element
    providers (`deps/gst-host/plugins`, uninstrumented). Their streaming threads hand off through
    core/base (pads, queues, bus), which are instrumented now.
  * Plugin registry: `scripts/qgc/gst-registry.sh` (host side) writes
    `deps/gst-c11/c11/registry.bin` natively. It bind-mounts the native build of the same
    plugins over the instrumented plugin dir, so the registry names the instrumented files.
    The run uses it with `GST_REGISTRY_UPDATE=no`. Scanning cannot happen under the model: an
    in-process scan (`GST_REGISTRY_FORK=no`) crashes libmodel (T10 SIGFPE in every run, or a
    segfault in `gst_caps_features_is_equal` while registering the opengl plugin; natively the same
    builds pass), and the forked scanner would start a model run of its own.
* Meson needs `scripts/qgc/mesonwrap/cc` around `bin/cc`. bin/cc puts
  `-Wno-unused-command-line-argument` *before* the arguments, meson's compile checks put
  `-Werror=unused-command-line-argument` after them, and every `-c` check then fails on the
  `-lmodel`/rpath that bin/cc adds (GLib: "Could not determine size of size_t"). The wrapper
  re-adds the flag last and appends `$CDS_EXTRA_FLAGS`.

### Run time (`scripts/qgc/run-c11glib.sh <Suite> [shard] [timeout]`)
`LD_LIBRARY_PATH = $C11TESTER_DIR : [$GST_PREFIX/lib :] deps/glib-c11/c11/lib : deps/gst-host/lib`.
Qt and QGC have RUNPATH (not RPATH), so LD_LIBRARY_PATH wins. `ldd` in the container shows
libmodel from wt-fix-prim, all five GLib libraries from `deps/glib-c11/c11/lib`, and (with
`GST_PREFIX`) every GStreamer library except libgstgl from `deps/gst-c11/c11/lib`. LD_DEBUG=libs
on qthreadloop shows `calling init` for `deps/glib-c11/c11/lib/libglib-2.0.so.0` and libgthread.
The container gets `--memory=40g --memory-swap=40g` (`MEM`), so a runaway execution is
OOM-killed. `GST_PLUGIN_SCANNER=scripts/qgc/gst-scanner-native.sh` runs the image's scanner with
the image's GLib. Without it the scanner loads the instrumented GLib, libmodel starts a model run
inside it, its stdout protocol breaks ("External plugin loader failed"), and GStreamer then loads
every plugin in-process. Batch: `scripts/qgc/c11glib-batch.sh <runs> <Suite[:shard]>...`
(logs and `summary.txt` in `scripts/qgc/logs/$TAG/`; its peakRSS column sums every QGC process
on the host, so it is wrong when two batches overlap; the numbers below come from a 2 s RSS sampler).

### Repros
| Repro | system libs | instrumented libs |
|---|---|---|
| `glibhb/asyncqueue` (GAsyncQueue hand-off), `-x50` | 2 races (both fields), 50/50 executions | **0 races**, 50/50 |
| `gsthb/atomicqueue` (GstAtomicQueue, lock-free on inline `g_atomic_*` in libgstreamer), `-x50`, instrumented GLib in both | 2 races, 50/50 | **0 races**, 50/50 (instrumented GStreamer) |
| `gsthb/bus` (GstBus post → `timed_pop`), `-x50`, instrumented GLib in both | 0 races, 50/50 (GstBus also takes a GMutex) | 50/50, 0 races with the first GStreamer build; with the final one, a SIGFPE (T10) while `gst_init` scans plugins in-process (this binary does not use the prebuilt registry) |
| `pollrepro/qthreadloop` (QThread exec, msleep 1, quit, wait; GLib dispatcher), 10 × `-x1`, 8 GB cap | 5/10 complete, 5 OOM | **7/10 complete**, 3 OOM |
| `pollrepro/qthreadloop_nosleep`, 10 × `-x1` | 10/10 | 10/10 |
| `glibhb/efdwake` (no GLib, no Qt: flag + eventfd wakeup, see T9), 20 × `-x1` | 9/20 complete, 11 OOM; natively always completes | n/a |

So instrumenting GLib removes the T7 false races at GLib hand-offs (asyncqueue). GStreamer's
own lock-free hand-offs (GstAtomicQueue, used by GstBus and buffer pools; inline atomics in
refcounts and flags) need GStreamer instrumented too (atomicqueue). The qthreadloop lost
wakeup is **not** fixed by instrumenting GLib: it is T9, a libmodel problem.
Builds: `bin/dk env CDSPASS_PLUGIN=... C11TESTER_DIR=... [CDS_EXTRA_FLAGS=...] scripts/qgc/{glibhb/build-c11glib.sh,glibhb/build-efdwake.sh,gsthb/build.sh}`.

### Smoke tests (`-x1`, one execution per process, 40 GB cap)
`C11TESTER_DIR=wt-fix-prim`, no shim. "GLib" = instrumented GLib, image's GStreamer
(`scripts/qgc/logs/glib/`, `C11TESTER="-x1"`). "GLib+GST" = instrumented GLib and GStreamer core+base
(`logs/gst3/`, `C11TESTER="-v1 -x1"`: without `-v` libmodel does not print the program's output, so
`-x1` alone shows no test totals). OOM = runaway (T9 shape), killed at the 40 GB cap after
3–5 min. Peak RSS of completed runs is from the sampler.

| Suite | libs | runs | completed | OOM (runaway) | crash | races | completed run: wall, peak RSS |
|---|---|---|---|---|---|---|---|
| StreamWatchdogTest | GLib | 3 | 0 | 3 | 0 | 0 | – |
| LogManagerTest | GLib | 3 | 2 (bug-free) | 1 | 0 | 0 | 109 s and 114 s; 1.0 GB and 6.0 GB |
| GstVideoReceiverComponentsTest | GLib | 3 | 1 (bug-free) | 2 | 0 | 0 | 247 s, 1.2 GB |
| GstHwBuffersTest | GLib | 3 | 0 | 3 | 0 | 0 | – |
| GstVideoReceiverRecordingTest 13/24 | GLib | 3 | 0 | 0 | 3 × T10 (~2 s in) | 0 | – |
| GstVideoReceiverPipelineTest 1/30 | GLib | 3 | 0 | 0 | 3 × T10 | 0 | – |
| GstHwBuffersTest | GLib+GST | 3 (+1 trial) | 1 + trial (4/4 pass) | 2 | 0 | 0 | 94 s, 0.9 GB |
| GstVideoReceiverComponentsTest | GLib+GST | 3 | 1 (**54/54 pass**, bug-free) | 2 | 0 | 15, 9, 9 | 254 s, 1.2 GB |
| GstVideoReceiverRecordingTest 13/24 | GLib+GST | 3 | 0 | 0 | 3 × T10 (~2 s in) | 3–4 | – |
| GstVideoReceiverPipelineTest 1/30 | GLib+GST | 3 | 0 | 0 | 3 × T10 | 2–4 | – |

* Natively each of these suites takes 0.3–2 s (see Workload). A normal instrumented execution
  stays around 1 GB; every OOM is a runaway.
* No `[BUG]` other than T10. No test assertion failed in any run that printed totals.
* Races with instrumented GStreamer: nearly all (13 of 15 in one run, 7 of 9 in another, all
  of them in the Recording/Pipeline runs) are the plain read of `GObject.ref_count` in
  `gst_object_unref`'s precondition (gstobject.c:262, `g_return_if_fail (... ref_count > 0)`), a
  field otherwise updated with `g_atomic_*`. The rest are in pad event dispatch
  (`gst_pad_send_event_unchecked`, gstpad.c:6056; `gst_pad_push_event_unchecked`, gstpad.c:5646).
  None of the old T7 hand-off sites (countBuffers, sendEventAsync, pad-probe copies) appears, but the
  GStreamer streaming suites never got far enough (T10) to show whether they are gone. Not classified.
* With instrumented GStreamer, T10 hits in `gst_mini_object_replace`
  (`cds_atomic_load64`) called from the host's uninstrumented `libgstvideoparsersbad` (h264parse)
  on a streaming thread. With only GLib instrumented, it hits in `QGCCacheWorker::run`. One
  guess, not checked: the read location was last written by uninstrumented code.
* Before the prebuilt registry, every GLib+GST run died during plugin scanning (`logs/gst/`,
  `logs/gst2/`), see above.

### New tool problems
* **T9 (fixed in lib-next 21f8ee0: pipes and eventfds are synchronising channel words): an fd-based wakeup (eventfd/pipe write → poll/read) carries no happens-before edge
  in libmodel, so a woken thread can read a stale flag and poll again with the wakeup
  already consumed: a lost wakeup.** This is the shape of every GLib/Qt event-loop wakeup
  (`g_wakeup_signal`/`QEventLoop::exit`): set a flag with a release store, write the eventfd;
  the loop polls, reads the eventfd, then loads the flag with acquire. Since the poll model
  (59059d6) re-polls every POLL_SLICE_NS and each slice is a THREAD_SLEEP action, the lost
  wakeup no longer hangs silently: it is a runaway (memory grows by about 0.3–0.6 GB/s) that
  never ends.
  * Repro without GLib or Qt: `scripts/qgc/glibhb/efdwake.c`. 11/20 `-x1` runs run away (OOM
    at 4 GB), natively 100% complete. qthreadloop's runaways (3/10 with instrumented GLib, 5/10
    with the image's) show the same picture in backtraces, taken with a SIGWINCH backtrace preload
    because gdb crashes (see below): the QThread worker cycles `g_main_context_iteration →
    ppoll → wait_ready → nanosleep → switch_thread`, and main (in `QThread::wait`) is never
    scheduled again. Without the msleep (quit before the worker polls) it never happens (10/10).
  * The QGC runaways look the same: a sampled LogManagerTest runaway has only GLib's
    `gmain` worker (`glib_worker_main`) and the QDBus QThread running, both cycling through poll
    slices, and the main thread never sampled (`scripts/qgc/logs/glib/bt/`).
  * Fix direction: treat a write to an fd as a release and a poll/read that observes it as an
    acquire (per fd), or model eventfd/pipe contents.
* **T10 (fixed in lib-next 21f8ee0; cause: mixed-width atomics): libmodel (wt-fix-prim) dies with SIGFPE in `RandomScheduler::selectWrite`**:
  `random() % rf_set->size()` with an empty set, after `process_read` removed every candidate
  write as violating modification order. It hits every GStreamer-suite run within about 2 s
  (RecordingTest 13/24, PipelineTest 1/30, with instrumented GLib and also with the image's GLib),
  on a 1-byte atomic load in `QGCCacheWorker::run` (QGCTileCacheWorker.cpp:110) or in
  `QSemaphore::release`, and in instrumented GStreamer's in-process plugin registration
  (`gst_mini_object_replace` in `gst_type_find_register`). With the main
  c11tester libmodel and the old shim, the same suite reaches the old T8 segfault instead (2 runs:
  1 OOM, 1 T8 plus T7 races), so it comes from the wt-fix-prim branch or is exposed by its poll model.
  Logs: `scripts/qgc/logs/glib-b/`, `logs/gst2/`.
* **T11 (minor, environment): gdb 17.1 in the image segfaults** as soon as a process that
  loads the instrumented GLib runs under it or is attached (with or without `-n`, with
  auto-solib-add off). The same program with the native GLib build works under gdb, and so do
  the instrumented .so files loaded statically. Workaround: a preload that dumps
  `backtrace()` on SIGWINCH, signalled per thread with tgkill (used for T9).

## Rerun with lib-next (2026-12-09 night)
Tools: `C11TESTER_DIR=/home/bdemsky/mc/benchmarks/lib-next`, `CDSPASS_PLUGIN=lib-next/libCDSPass.so` (libmodel 21f8ee0,
sha256 `f6300434b4b8c0b6…`; pass 5a65185, `db930d934a115885…`; the README describes them). Qt and QGC are still
the old-plugin builds. Every `cds_*` symbol needed by them and by the new GLib and GStreamer (58 in all)
is exported by lib-next's libmodel.

* **Rebuild** (6 jobs, no `C11TESTER_NATIVE`, no `CDS_EXTRA_FLAGS`; about 3 min in all):
  ```
  T="CDSPASS_PLUGIN=$PWD/lib-next/libCDSPass.so C11TESTER_DIR=$PWD/lib-next"
  bin/dk env J=6 FRESH=1 $T scripts/qgc/glib-build.sh c11
  bin/dk env J=6 FRESH=1 scripts/qgc/gst-build.sh native
  bin/dk env J=6 FRESH=1 $T scripts/qgc/gst-build.sh c11
  scripts/qgc/gst-registry.sh            # host side
  ```
* **Repros** (rebuilt with lib-next):
  | Repro | Result |
  |---|---|
  | `glibhb/efdwake` (T9) | 20/20 `-x1` complete, and `-x50` 50/50 (before: 9/20) |
  | `glibhb/asyncqueue` `-x50` | image's GLib 2 races, instrumented 0, 50/50 both |
  | `gsthb/atomicqueue` `-x50` | image's GStreamer 2 races, instrumented 0, 50/50 both |
  | `gsthb/bus` `-x50` | 0 races, 50/50 both; with in-process plugin scanning (T10 before) 3/3 |
  | `pollrepro/qthreadloop` 10 × `-x1` | **10/10** with instrumented GLib, 10/10 with the image's; `-x50` 50/50 |
* **QGC smoke** (`C11TESTER="-v1 -x1"`, 3 runs each, 40 GB cap, absolute `GST_PREFIX`; logs and
  `summary.txt` in `scripts/qgc/logs/next-glib/` and `next-gst/`). Peak = the run's container cgroup
  `memory.peak` (c11glib-batch.sh now reads it via `--cidfile`; includes page cache).

  | Suite | GLib only: completed, tests, wall, peak, races | GLib+GStreamer: completed, tests, wall, peak, races |
  |---|---|---|
  | StreamWatchdogTest | 3/3, 17/17 pass, 3 s, 1.1 GB, 0 | – |
  | LogManagerTest | 3/3, 8/8, 3 s, 1.1 GB, 0 | – |
  | GstVideoReceiverComponentsTest | 3/3, 54/54, 4 s, 1.4 GB, 0 | 3/3, 54/54, 3 s, 0.8 GB, 8–9 |
  | GstHwBuffersTest | 3/3, 4/4, 3 s, 1.1 GB, 0 | 3/3, 4/4, 2 s, 0.6 GB, 0 |
  | GstVideoReceiverRecordingTest 13/24 | 3/3; 1 pass, 2 × 1 FAIL; 7 s, 2.3 GB, 1–4 | 3/3; 3 × 1 FAIL; 7–8 s, 2.1 GB, 215–233 |
  | GstVideoReceiverPipelineTest 1/30 | 3/3; 1 pass, 2 × 1 FAIL; 5 s, 1.8 GB, 0–2 | 3/3; 3 × 1 FAIL; 5–6 s, 1.5 GB, 110–134 |

  Every execution counts as bug-free: no runaway, no timeout, no `[BUG]`. Natively these suites take
  0.3–2 s, so the virtual clock makes them nearly native speed.
* **Test failures** (10 of 12 Recording/Pipeline runs, both configurations, not classified):
  * 9 × `_testStreamingStatesAndDisplay` / `_testStopRecordsFramesStillQueued` fail QGC's strict
    log check on the GStreamer critical `gst_pad_peer_query: assertion 'GST_IS_QUERY (query)' failed`.
    With `QGC_ENV=G_DEBUG=fatal-criticals` (new run-script option) the stack is a GstTask thread in the
    host's uninstrumented `libgstrtpmanager.so` (rtpjitterbuffer `pop_and_push_next`,
    gst-plugins-good 1.28.2 gstrtpjitterbuffer.c:4072), passing a stale query item.
    The query was queued by the upstream thread in `gst_rtp_jitter_buffer_sink_query`, which waits with
    `JBUF_WAIT_QUERY` (gstrtpjitterbuffer.c:273): a single `g_cond_wait` with **no predicate loop**.
    A spurious wakeup lets that thread return and release the query while the item is still queued.
    GLib allows spurious `g_cond_wait` wakeups, and libmodel's futex model produces them (a wake wakes
    every registered waiter; futex words that hash together share a wake word).
    Repro of the tool side: `scripts/qgc/glibhb/condspurious.c` (single `g_cond_wait`, signals on an
    unrelated GCond): returns early in 1/200 model executions, 0/200 native. Log:
    `scripts/qgc/logs/next-dbg/pipe-fatal-1.log`.
  * 1 × `_testStopRecordsFramesStillQueued`: `recorded >= queuedAtStop` (RecordingTest.cc:775), the
    same assertion that failed once in the first session (with the shim).
* **Races**: 1081 over all 30 lib-next runs, nearly all with instrumented GStreamer. None has its
  racing access in QGC code (1050 in libgstreamer, 17 in libgobject, 13 in coreelements, 1 in
  libgstbase). Most (about 85%) are the plain read of `GObject.ref_count` in `gst_object_unref`'s
  `g_return_if_fail` (gstobject.c:262), a field otherwise updated with `g_atomic_*`. The rest:
  `priv->last_time` written in `gst_clock_get_time`'s seqlock read loop (gstclock.c:971),
  `pad->ABI.abi.last_flowret` (gstpad.c:4582 / 6056), multiqueue `sq->srcresult` (gstmultiqueue.c:2406),
  gobject.c:993/1769 and gvalue.c:214. With only GLib instrumented: 0–4 per run (gvalue.c:214 ←
  `gst_structure_free`, gobject.c:1769). Not classified.
* **T12 (new, lib-next): reading a pipe whose writer is another process returns EOF.**
  lib-next models pipes as channels, so a pipe shared with a spawned process stops working.
  GStreamer's external plugin scanner (`g_spawn_async_with_pipes`) therefore fails ("External
  plugin loader failed") in all 18 GLib-only runs, and GStreamer falls back to loading every plugin
  in-process under the model. The runs still completed. The GLib+GStreamer runs use the prebuilt
  registry and are unaffected.
  * Repro `scripts/qgc/glibhb/pipespawn.c` (built by `build-efdwake.sh`): `posix_spawn` `/bin/cat` on
    two pipes, write a line, read it back. Natively and with wt-fix-prim's libmodel: `got: hello`.
    With lib-next: `got: (n=0)`.
  * Fix direction: keep a pipe on the kernel path once either end is inherited by an exec'd or
    spawned process (or once fd actions dup2 it), or always pass data through the kernel and model
    only the synchronisation.

## What remains
1. Fix T4 in libmodel (model `poll`/`ppoll`/`select` like `epoll_wait`, or better, as a
   blocking wait on fd readiness), then look at T5 and T8. Then rerun
   `scripts/qgc/c11-campaign.sh` without the shim.
2. T7: done by instrumenting GLib and GStreamer core+base (second session). Rebuild them with the
   merged tools: `bin/dk env CDSPASS_PLUGIN=… C11TESTER_DIR=… FRESH=1 scripts/qgc/glib-build.sh c11`,
   then `scripts/qgc/gst-build.sh native` and `c11` the same way, then `scripts/qgc/gst-registry.sh` on
   the host. Drop `CDS_EXTRA_FLAGS` once plugin and libmodel agree on `cds_spin_begin/end`.
   T9 and T10 are fixed in lib-next, and the suites now complete (see "Rerun with lib-next").
   Next: T12 (pipes to spawned processes). Then rebuild Qt and QGC with the merged plugin, and
   run more executions per suite (`-x` > 1) now that runs are fast.
3. QGCRhiCapture.cc needs a Qt with xcb (image packages `libxcb-*-dev`,
   `libxkbcommon-x11-dev`) and an X server (Xvfb) for its test. Otherwise it is out of reach.
4. Image packages that would remove the vendored dirs: `libgstreamer-plugins-extra1.0-dev`,
   `gstreamer1.0-plugins-{base,good,bad,ugly}`, `gstreamer1.0-libav`, `uv` (or
   python3-jinja2/lxml/defusedxml).

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T4 (`poll` not modelled): **FIXED (6919b54)**: `pollrepro/poll.c` 20/20 `got x`; `pollrepro/qthreadloop` and `qthreadloop_nosleep` (in bin/dk, no shim) 20/20 each. `pollshim.so` is no longer needed for these.
* T6 (CDSPass invalid IR on sqlite3.c): **FIXED (6919b54, pass 28ad36f)**: `opt-21` on `sqlitecrash/reduced.ll` passes the verifier and the full `sqlite3_fts5.i` compiles at -O2 through bin/cc. The `C11TESTER_NATIVE` exclusion for sqlite3.c is no longer needed (not rebuilt).
* T12 (pipe read from another process returns EOF): **FIXED (6919b54)**: `glibhb/pipespawn.c` 5/5 `got: hello`.
* T7 (hand-off through uninstrumented GLib): **still open** (TI-48): `glibhb/asyncqueue.sysglib` and `asyncqueue` `-x50`: 2 race reports (`it->a`, `it->b`). Instrumented GLib remains the workaround.
* T5 and T8: **not rechecked** (they need the QGC GStreamer suites).
