# M2 brpc (apache/brpc) — bring-up status

* Pinned SHA: `728fc108ea1f5c07aeae5167546462a05edcf47e` (shallow fetch) in `src/brpc`.
* Top atomic files (CSV `top_atomic_files`): `brpc/socket.cpp`, `brpc/rdma/srq_worker.cpp`
  (RDMA, skipped per selection doc), `butil/resource_pool_inl.h`, then `butil/object_pool_inl.h`.
* Status (rerun 2026-12-09, tool e142e53): **builds and runs**, including the bthread tests that
  hung before (raw futex now modelled). See "Rerun 2026-12-09" below; the sections after it are the
  original bring-up (tool 50d7da7 and earlier) and are kept for the change log.

## Rerun 2026-12-09 (tool e142e53)

Tool: c11tester e142e53 (includes 50d7da7 free/realloc forget model state, 4f58438/93bbe49 condvar
waiter + getopt, e142e53 converted plain stores get the thread's clock vector) and the rebuilt
CDSPass plugin (stores to fields of escaping stack objects now instrumented). libmodel/plugin not
rebuilt by me.

Rebuild (whole instrumented tree cleaned, then rebuilt; `build.sh` now takes `JOBS`, default 8):
```
bin/dk bash -c 'cd src/brpc/build-c11 && ninja -t clean'
bin/dk env JOBS=2 scripts/brpc/build.sh c11 test_butil brpc_socket_unittest bthread_work_stealing_queue_unittest bthread_execution_queue_unittest
bash scripts/brpc/reduce_sizes.sh        # now also reduces SocketTest.multi_threaded_write, see below
bin/dk env JOBS=2 scripts/brpc/build.sh c11 brpc_socket_unittest
bin/dk env JOBS=2 scripts/brpc/build.sh native brpc_socket_unittest bthread_execution_queue_unittest
```
Log: `scripts/brpc/logs/rebuild-c11-20261209.txt`. Binaries grew (test_butil 49.3 → 51.1 MB),
consistent with the extra store instrumentation.

New size reduction (protocol (a), counts only; in `reduce_sizes.sh`/`.diff`):
`SocketTest.multi_threaded_write` 8 writer pthreads × 20000 writes → 2 × 20. Unreduced, 2 of 2
executions failed the test's own 2-second wall-clock check (`LOG(FATAL) "Wait too long!"`,
brpc_socket_unittest.cpp:1614, then a SIGSEGV in the fatal-log path), i.e. a timing artifact of the
~30x slowdown, not a finding (log `logs/r1209/bt2-multi_threaded_write.txt`).

Runs (`scripts/brpc/run.sh c11 BIN CASE N TIMEOUT`, still with `mdestroy_shim.so`; logs in
`scripts/brpc/logs/r1209/`, `pools_summary.txt`, `sock200_summary.txt`). Executions are now counted
"complete" (main's exit ends the execution), so the totals line is meaningful; race reports still
do not mark an execution buggy.

| Component | gtest case | execs | instr. s/exec | native s/run | result | vs previous |
|---|---|---|---|---|---|---|
| ResourcePool | ResourcePoolTest.get_and_return_int_multiple_threads | 500 | 0.065 | 0.009 | 500 complete, **0 races** | F1 **gone** |
| ResourcePool | ResourcePoolTest.free_chunk_count_tracks_push_and_pop | 500 | 0.060 | <0.01 | 500 complete, 0 reports | unchanged |
| ObjectPool | ObjectPoolTest.get_and_return_int_multiple_threads | 500 | 0.064 | <0.01 | 500 complete, **0 races** | F1 **gone** |
| ObjectPool | ObjectPoolTest.describe_while_creating_objects | 500 | 0.061 | <0.01 | 500 complete, 0 reports | unchanged |
| ObjectPool | ObjectPoolIdleTest.concurrent_borrow_return_and_process | 500 | 0.093 | 0.009 | 500 complete, 0 reports | unchanged |
| ObjectPool | ObjectPoolTest.free_chunk_count_tracks_push_and_pop | 500 | 0.060 | <0.01 | 500 complete, 0 reports | unchanged |
| Socket write queue | SocketTest.idle_writer_handoff | 200 | 0.33 | 0.007 | 200 complete, 0 reports | unchanged (0.26 → 0.33 s) |
| Socket versioned ref | SocketTest.not_recycle_until_zero_nref | 200 | 0.048 | <0.01 | 200 complete, 0 reports | unchanged |
| Socket versioned ref | SocketTest.removal_racing_with_revival | 200 | 0.045 | <0.01 | 200 complete, 0 reports | unchanged |
| Socket + bthread | SocketTest.concurrent_removal_and_revival (unmodified) | 200 | 0.80 | 0.39 (4 ms test) | 200 complete; 1 race site (F2) | **runs now** (hung before); F2 unchanged |
| Socket + bthread | SocketTest.multi_threaded_write (reduced) | 200 | 0.070 | 0.48 (102 ms test) | 189 complete, **11 SIGSEGV (F3)**; race sites R1–R4 | **runs now**; F3, R1–R4 **new** |
| ExecutionQueue (bthread) | ExecutionQueueTest.single_thread (unmodified) | 200 | 0.067 | 0.35 | 200 complete; R1 | **new test**; R1 |
| ExecutionQueue | ExecutionQueueTest.idle_owner_handoff (unmodified) | 200 | 0.36 | 0.39 | 200 complete, 0 reports | **new test** |

No hang, deadlock or tool crash in any run (T4 is gone). Race sites below come from
`scripts/brpc/classify.sh LOG` (first frame after libmodel, symbolized; run under `bin/dk`).

Findings, as reported (classification is a reading of the source, not verified further):
* F1 (push_free_chunk heap-reuse races): **gone** in 3000 pool executions, as expected from 50d7da7.
* F2: **unchanged** (same report, now symbolized precisely): write/write on the stack object
  `RemovalRace::ready` (`bthread::CountdownEvent`): `countdown_event.cpp:56`
  `_wait_was_invoked = true;` by main (test :1384) and by the helper pthread (test :1359), both of
  which call `wait()` on the same event. That is a real plain-bool write/write race in the
  program (benign: both write `true`). 1 site, reported in 2 of the first executions only (dedup).
  Repro: `scripts/brpc/run.sh c11 brpc_socket_unittest SocketTest.concurrent_removal_and_revival 5 300`.
* F3 (**new**): `[BUG] Segmentation fault` in 11 of 200 executions of reduced
  `SocketTest.multi_threaded_write`, always at the same main-stack address, in
  `bthread::TaskControl::print_rq_sizes` writing `nums[i]` (task_control.cpp:752, called from the
  test at :1634 `print_rq_sizes(std::cout)`). `nums` is a VLA sized by a relaxed load of
  `_tagged_ngroup` taken *before* `_modify_group_mutex`; the loop under the lock re-reads the count
  and writes `nums[i]` without a bound check (the comment "ngroup < _ngroup: just ignore" is not
  implemented). If the first relaxed read returns a smaller (stale, C11-legal) count than the one
  seen under the lock, the loop writes past the VLA. So this looks like a genuine C11-allowed bug
  (natively the window is a worker being added between the two reads), not a tool artifact; not
  confirmed with gdb. Native: passes. Repro:
  `scripts/brpc/run.sh c11 brpc_socket_unittest SocketTest.multi_threaded_write 200 1800` (log
  `logs/r1209/bt200-multi_threaded_write.txt`).
* R1 (**new**): `bthread::TaskControl::worker_thread` task_control.cpp:129 (`BT_VLOG` =
  `VLOG(100)`: the per-site `static const int* vlocal` of `BAIDU_VLOG_IS_ON` is read by every worker)
  vs. `logging::add_vlog_site` logging.cc:1875 (`*v = &site->v()`, plain write). Real unsynchronized
  lazy initialization in brpc's logging (benign by design). Seen in multi_threaded_write and
  ExecutionQueueTest.single_thread (2 sites at :129 + 1 at logging.cc:1875).
* R2 (**new**, suspected **false positive**, tool): `butil::IsIOBufProfilerEnabled/Samplable`
  iobuf_profiler.cpp:72/76 read `g_iobuf_profiler_enabled`/`_sample_rate` right after
  `pthread_once(&g_iobuf_profiler_info_once, InitGlobalIOBufProfilerInfo)`, racing with the
  initializer's write in another thread. libmodel does not intercept `pthread_once`, so glibc's
  internal acquire/release is invisible and the model has no happens-before from the initializer
  to later callers. Minimal repro **T6**: `scripts/brpc/repro/once.c` (2 threads call
  `pthread_once`, then read a global written only by the init routine): 50 executions → 1
  `Data race detected` at once.c:12. Build/run:
  `bin/dk cc --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -g once.c -o once; C11TESTER='-v1 -x50' bin/dk ./once`.
  (If two threads contend inside `pthread_once`, glibc also futex-waits internally, outside the model.)
* R3 (**new**): `TaskGroup::start_background<true>` task_group.cpp:585
  (`m->priority_index = _cur_meta->priority_index;`), 1 site in multi_threaded_write. Unclassified.
* R4 (**new**, only in the unreduced run that hit the FATAL path): `logging::CreateLogStream`
  logging.cc:1224/1236, `bthread::KeyTable::set_data` key.cpp:196, `TimerThread` timer_thread.cpp:337,
  `bvar::SamplerCollector`. Unclassified; they come from the `LOG(FATAL)` timeout path.

Tool problems after the rerun:
* T1–T5 all **fixed**: recompiled repros `rw2`, `mdestroy` (destroy returns 0), `reuse` (no race),
  `futex`, `idle_exit` each 20/20 complete, no reports (outputs `scripts/brpc/repro/out-*.txt`).
  The `mdestroy_shim.so` preload is no longer needed: `NOSHIM=1 run.sh` (new switch) passes
  ResourcePool get_and_return 100/100 and concurrent_removal_and_revival 20/20 with the same
  reports. The `libgflags_nothreads` configure workaround (T1) was kept; dropping it needs a
  reconfigure, not done.
* T6 (new): `pthread_once` not modelled (R2 above).
* T7 (new, minor, no repro): in 2 of 3000 pool executions the captured program output of one
  execution is all NUL bytes (`ObjectPoolTest.get_and_return_int_multiple_threads` exec 53,
  `ObjectPoolIdleTest.concurrent_borrow_return_and_process` exec 40); the executions are counted
  complete and bug-free. Output capture only.

## Original bring-up

## Build (scripts in `scripts/brpc/`)

```
bin/dk scripts/brpc/build.sh native test_butil brpc_socket_unittest bthread_work_stealing_queue_unittest bthread_execution_queue_unittest
bin/dk scripts/brpc/build.sh c11    test_butil brpc_socket_unittest bthread_work_stealing_queue_unittest bthread_execution_queue_unittest
```
`build.sh` = CMake/Ninja, Debug, `-DBUILD_UNIT_TESTS=ON -DDOWNLOAD_GTEST=OFF
-DBRPC_SYSTEM_GTEST_SOURCE_DIR=/usr/src/googletest`, C/CXX = `bin/cc`/`bin/c++` (c11) or clang-21 (native).
Workarounds, all in `build.sh`:
* **Container toolchain**: gcc-16 is installed without `libstdc++-16-dev`, so clang-21 picks
  GCC 16 and every C++ link fails with `cannot find -lstdc++` (bin/c++ too, for every project).
  Workaround: `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15` in CFLAGS/CXXFLAGS/LDFLAGS.
  Proper fix: add `libstdc++-16-dev` to the image (or remove gcc-16).
* `libprotoc.so` dev symlink missing (package `libprotoc-dev`): `-DPROTOC_LIB=/usr/lib/x86_64-linux-gnu/libprotoc.so.32`.
* gperftools missing (`libgoogle-perftools-dev`; tcmalloc would not work with C11Tester anyway):
  `-DGPERFTOOLS_TCMALLOC_AND_PROFILER=pthread` (dummy).
* `-DGFLAGS_LIBRARY=/usr/lib/x86_64-linux-gnu/libgflags_nothreads.so`: the threaded libgflags
  takes a heap `pthread_rwlock_t` in a static constructor, which livelocks C11Tester (tool problem T1).
* `-DNO_PTHREAD_MUTEX_HOOK` (brpc's own switch): otherwise brpc interposes `pthread_mutex_*` and
  forwards with `dlsym(RTLD_NEXT)`, so lock goes to libmodel while destroy goes to glibc.
* Run-time: `LD_PRELOAD=scripts/brpc/mdestroy_shim.so` (no-op `pthread_mutex_destroy`) works around
  tool problem T2. It is built with `bin/dk clang-21 -shared -fPIC -O2 scripts/brpc/mdestroy_shim.c -o scripts/brpc/mdestroy_shim.so`.
* No PLAIN_SKIP / NATIVE exceptions.
* `scripts/brpc/dkm` is `bin/dk` plus `--memory=16g`. It is needed because one hang (T1) ate 176 GB of host RAM before I killed it.

## Workload (protocol option (a): the project's own gtest cases, size reduction only)
`scripts/brpc/reduce_sizes.sh` (diff in `reduce_sizes.diff`) changes only counts in
`test/resource_pool_unittest.cpp` and `test/object_pool_unittest.cpp`:
16+16 threads → 2+2; get/return N 100000→300 (more than one 256-item free chunk, so the
global free-chunk list is used), 5 rounds → 2; new/delete N 100000→50, 1 round;
`kDescribeRaceObjectCount` 100000→300; `concurrent_borrow_return_and_process` 4 workers × 1000 → 2 × 3.
Socket tests are used unmodified.

Run: `scripts/brpc/run.sh c11|native BINARY 'Suite.Case' EXECS TIMEOUT` (one gtest case per
run; `-v2`, because executions are never counted "complete": bvar's sampler thread, started in a
static constructor, never exits. So `-v1` hides the program output, and the totals line always
says 0 complete/0 buggy).
The model starts in static init (bvar sampler pthread_create), so every execution replays gtest main.

| Component (file) | gtest case | execs | instr. s/exec | native s/run | result |
|---|---|---|---|---|---|
| ResourcePool (resource_pool_inl.h) | ResourcePoolTest.get_and_return_int_multiple_threads | 500 | 0.064 | 0.009 | 500 pass; 2 race reports (see F1) |
| ResourcePool | ResourcePoolTest.free_chunk_count_tracks_push_and_pop | 500 | 0.061 | <0.01 | 500 pass, no reports |
| ObjectPool (object_pool_inl.h) | ObjectPoolTest.get_and_return_int_multiple_threads | 500 | 0.061 | <0.01 | 500 pass; 2 race reports (F1) |
| ObjectPool | ObjectPoolTest.describe_while_creating_objects | 500 | 0.060 | <0.01 | 500 pass, no reports |
| ObjectPool | ObjectPoolIdleTest.concurrent_borrow_return_and_process | 500 | 0.092 | 0.009 | 500 pass, no reports |
| ObjectPool | ObjectPoolTest.free_chunk_count_tracks_push_and_pop | 500 | 0.056 | <0.01 | 500 pass, no reports |
| Socket write queue (socket.cpp) | SocketTest.idle_writer_handoff | 200 | 0.26 | 0.007 | 200 pass, no reports |
| Socket versioned ref (socket.cpp) | SocketTest.not_recycle_until_zero_nref, removal_racing_with_revival | 200 each | 0.04 | <0.01 | 200+200 pass, no reports |
| Socket + bthread | SocketTest.concurrent_removal_and_revival | 1 | hang | 0.009 | hangs: bthread worker in futex (T4); 1 race report first (F2) |
| Socket + bthread | SocketTest.multi_threaded_write | 1 | hang | 0.16 | hangs: T4 |

Logs: `scripts/brpc/logs/` (`v2-*.txt` for the 500-execution pool runs, `sock20-*`, `sock200-*`).

## Findings (as reported, unclassified)
* F1: `Data race detected` in `ResourcePool<D>::push_free_chunk` (resource_pool_inl.h:550/552,
  write of `p->nfree` and memcpy into a block that was just malloc'd) against an earlier read by the
  other thread; the same in `ObjectPool::push_free_chunk` (object_pool_inl.h:629). Most likely a
  false positive from heap reuse (T3): the block was read in `pop_free_chunk` and `free()`d by the other thread.
  Repro: `scripts/brpc/run.sh c11 test_butil ResourcePoolTest.get_and_return_int_multiple_threads 10`.
* F2: one race report on a main-thread stack address (write8, thread 3 vs main,
  brpc_socket_unittest.cpp:1385, `bthread::CountdownEvent` on the stack) just before the futex hang.
  Unresolved. Repro: `scripts/brpc/run.sh c11 brpc_socket_unittest SocketTest.concurrent_removal_and_revival 20 300`.
* No assertion failures, crashes or deadlocks in the runs that completed. All tests pass natively.

## bthread vs the C11Tester thread model
* bthread runs M:N user threads on worker pthreads (TaskControl/TaskGroup), with its own
  context switch (`bthread_jump_fcontext`, asm) and work-stealing queues. C11Tester models each
  pthread as a model thread and runs one at a time. The fcontext stack switch itself did not
  cause visible trouble (the model tracks the current thread, not the stack). But the C11Tester
  race detector sees every bthread on a worker as the same model thread, so it cannot report
  bthread-vs-bthread races on the same worker.
* Blocker: idle workers park in `ParkingLot::wait` → `syscall(SYS_futex, FUTEX_WAIT_PRIVATE)`.
  `butex_wait` from pthreads (e.g. `bthread::CountdownEvent`) does the same. libmodel
  doesn't intercept raw futex, so the running model thread blocks in the kernel, and nobody can
  ever wake it, because all other model threads are parked inside libmodel (T4). Every test that
  starts bthread workers (anything that runs `bthread_start_*`, the event dispatcher, KeepWrite,
  or `CountdownEvent`) hangs after a few executions or immediately.
* To make bthread tests work, the tool would need a futex model (WAIT/WAKE on raw syscall, or
  interposing `syscall`), or the worker idle path would need to be compiled to use
  `pthread_cond`. brpc has no such build switch.

## Tool problems (C11Tester), with minimal repros in `scripts/brpc/repro/`
Build each with `bin/dk cc --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -g X.c -o X` and run with `C11TESTER='-v1 -x5'`.
* **T1 `pthread_rwlock_wrlock` on a lock whose memory was non-zero before `pthread_rwlock_init`
  never succeeds** (`rw2.c`, `rw4.c`, `rw5.c`). In randomized mode the single thread yield-retries
  forever and the action list grows without bound: 176 GB RSS for brpc/gflags. In the tiny
  repro the process instead exits silently with rc 0 and no summary. Same with zeroed memory
  (`rw3.c`): works. `pthread_rwlock_init` writes zeros with plain stores, and the model's CAS
  apparently still reads the stale value. Hit by libgflags' FlagRegistry (heap rwlock, static constructor).
* **T2 `pthread_mutex_destroy` is not intercepted** (`mdestroy.c`). libmodel's
  `pthread_mutex_init` never initializes the native object, so glibc's destroy on stale memory
  returns EBUSY (16, vs 0 natively). gtest's `Mutex::~Mutex` treats that as FATAL. Every
  gtest-based benchmark with stack/heap mutexes on dirty memory will hit this.
* **T3 heap reuse gives false races** (`reuse.c`, 5 executions → one report at reuse.c:21).
  malloc/free are not interposed, so shadow state is not reset when glibc hands a block freed by
  thread A to thread B.
* **T4 raw futex syscall blocks the process** (`futex.c`: hangs after 3 of 20 executions, rc 124;
  natively instant). This affects bthread, and likely folly/abseil/any code with its own futex parking.
* T5 (found on Halide, repro also here: `idle_exit.c`): "Deadlock detected" when main exits while another thread is parked in `pthread_cond_wait`.
* Minor: data race reports never mark an execution buggy (`Number of buggy executions: 0` even
  with races), and executions where a background thread is still running at exit are never
  "complete", so `-v1` prints nothing for them.

## What remains
* (2026-12-09) Bthread tests now run. Not yet run: other bthread-based socket tests (keepalive,
  health_check, …; most need a server/event dispatcher and longer timeouts), the rest of
  `bthread_execution_queue_unittest`, and `WSQTest.sanity` (pure pthread; needs a size reduction:
  N=512Ki, 8 stealers).
* Triage F3 (print_rq_sizes out-of-bounds write) with gdb; T6 (`pthread_once`) is for the tool lead.
* Drop `gflags_nothreads` (T1 fixed) and the shim (T2 fixed) in a clean reconfigure.

## Lead's notes 2026-12-09

* F3 confirmed by reading `TaskControl::print_rq_sizes` (task_control.cpp, upstream 728fc10):
  `nums` is sized from relaxed loads of `_tagged_ngroup` before `_modify_group_mutex`; the loop
  under the lock writes `nums[i]` for every group with no bound, although the comment says
  "ngroup < _ngroup: just ignore". A group added between the two reads overflows the array; this is
  a TOCTOU that is also possible natively (not specific to weak memory). Severity low (diagnostic
  path). Classified: **real bug** (not reported upstream; no GitHub actions under the protocol).
* With the merged library (aa8a0ee) the once race R2 is gone. The same run first aborted ("execution
  process exited with status 139") because the overflow corrupted a pointer later used in an atomic
  load, which faulted inside the model; fixed by probing the address before entering the model
  (165f980, branch `probe-addr`): 200 executions complete, 13 report the segfault
  (`scripts/brpc/logs/r1209/probe-bt200.txt`).

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T6 (`pthread_once`) was fixed in 4723c92; T1-T5 repros (`idle_exit.c` 20/20 on 6919b54) stay clean.
* T7 (NUL output): **not rechecked** (no repro).
