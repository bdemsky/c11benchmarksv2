
## 3. Result of applying the protocol (snapshot 2026-12-08)

### 3.1 Funnel

| Step | Count | Notes |
|---|---|---|
| Population P | 1024 | 594 C++ and 430 C repositories |
| Scanned | 1022 | 2 not scanned because their very large tarballs never finished downloading: `Asuswrt-Merlin/asuswrt-merlin.ng` (router firmware, would be X-OS anyway) and `sebastianstarke/AI4Animation` (mostly Unity/C# and data). Both appear in the CSV as `scan error` |
| Stage 1 (S ≥ 20) | 183 | sensitivity: 237 pass at T=10, 111 at T=50, 70 at T=100 |
| M1 too young | 26 | many are 2025–2026 AI-era repositories with very high stars |
| M2 inactive | 1 | EASTL |
| X-OS | 18 | Linux and its forks, FreeBSD, SerenityOS, ReactOS, ESP-IDF, RT-Thread, firmware, ... |
| X-PLAT | 12 | Windows-only, ARM64-host-only emulators (box64, FEX), dxvk, mobile SDKs |
| X-HW | 2 | NCCL, CUTLASS |
| X-STD | 3 | gcc, cosmopolitan, MSVC STL |
| X-FORK / X-FAM | 2 / 7 | AliSQL, naiveproxy / whisper.cpp, ggml, PowerInfer, BambuStudio, Redot, AzerothCore, UDPspeeder |
| CTRL pool | 7 | folly, mimalloc, oneTBB, jemalloc, abseil, taskflow, tcmalloc |
| **Eligible** | **105** | 57 L (≥ 500 KLOC), 48 M |
| **Selected** | **20** | top 10 by S in each stratum |

Robustness checks:

* At T=50 the selected 20 are *identical* to those at T=20.
* Moving the stratum boundary to 250 KLOC changes the medium half. Promoted:
  miniaudio, tbox, JoltPhysics, swoole, MangoHud, crossdesk. Moved to the large
  stratum: brpc, PCSX2, fastllm, shadPS4, Halide, qgroundcontrol.
* Selection is therefore sensitive to that boundary, which is a reason to fix
  it before any tool run (open decision 1).

### 3.2 Selected programs (main set, 20)

The columns are:

* "S": acquire/release-family tokens plus wrapper tokens, in own non-test code.
* "acq/rel/ar": the counts of acquire, release and acq_rel tokens.
* "rlx/sc": the counts of relaxed and explicit seq_cst tokens.
* "ops": atomic RMW, load and store sites (lexical).
* "asm": inline-asm atomic sites.
* "Hist": GitHub commit-search hits for ordering-related / race-related
  messages (approximate).

The CSV has more columns, including the SHA, test LOC, thread-creation sites,
library includes, Debian packaging, top files with heuristic function names,
and mined fix commits.

| ID | Repository @ SHA | Lang | Stars | Own KLOC (tests) | S | acq/rel/ar | rlx/sc | ops | asm | Build | Debian | Hist |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| L1 | kvcache-ai/Mooncake @90368daa | C++ | 7.2k | 738 (319) | 1161 | 592/375/194 | 882/9 | 2161 | 0 | CMake | no | 30/18 |
| L2 | yugabyte/yugabyte-db @8dc0c4b1 | C++ (GitHub says C: bundled PG) | 10.7k | 3746 (618) | 1117 | 566/374/169 | 385/19 | 1700 | 80 | custom `yb_build.sh` over CMake, own LLVM toolchain | no | 184/1038 |
| L3 | meta/hhvm @72fbaea1 | C++ | 18.7k | 1068 (90) | 710 | 389/180/128 | 83/0 | 848 | 4 | CMake, many deps (folly, boost) | no | 173/227 |
| L4 | grpc/grpc @5195bfdd | C++ | 45.5k | 1059 (368) | 388 | 175/69/144 | 587/2 | 973 | 0 | CMake or Bazel | yes (exp.) | 21/416 |
| L5 | meta/rocksdb @cf788630 | C++ | 32.5k | 963 (417) | 338 | 184/123/31 | 537/28 | 931 | 0 | CMake / Make | yes | 69/344 |
| L6 | arangodb/arangodb @3eea02b3 | C++ | 14.3k | 1267 (497) | 334 | 160/145/28 | 628/28 | 1101 | 0 | CMake, large | no | 29/124 |
| L7 | catboost/catboost @ad1bcdcf | C++ | 9.2k | 665 (38) | 281 | 182/92/5 | 74/23 | 438 | 2 | CMake generated from ya.make; clang-only toolchain | no | 13/34 |
| L8 | ClickHouse/ClickHouse @d11d85f2 | C++ | 51.5k | 3331 (306) | 274 | 152/98/24 | 1395/86 | 2079 | 15 | CMake; officially clang-only | old (bookworm) | 515/2413 |
| L9 | stenzek/duckstation @9b772456 | C++ | 11.1k | 1048 (66) | 269 | 125/110/34 | 137/0 | 441 | 6 | CMake, Qt6, SDL3 | no | 2/9 |
| L10 | v8/v8 @4bbd618d | C++ | 25.4k | 2661 (576) | 243 | 111/103/24 | 732/62 | 1035 | 6 | GN + bundled clang | no | 226/1038 |
| M1 | gnif/LookingGlass @1b485305 | C | 5.8k | 192 (23) | 879 | 441/335/103 | 257/52 | 1078 | 0 | CMake | yes (sid) | 3/11 |
| M2 | apache/brpc @728fc108 | C++ | 17.7k | 365 (120) | 438 | 207/158/30 | 778/11 | 1197 | 28 | CMake / Bazel (gflags, protobuf, leveldb, openssl) | no | 6/6 |
| M3 | lightvector/KataGo @95923f57 | C++ | 5.3k | 145 (39) | 307 | 200/80/26 | 47/3 | 359 | 0 | CMake (Eigen CPU backend available) | no | 2/2 |
| M4 | PCSX2/pcsx2 @90d95dd5 | C++ | 16.2k | 437 (3) | 196 | 99/89/7 | 87/0 | 286 | 0 | CMake, Qt6 | yes (sid) | 16/15 |
| M5 | ztxz16/fastllm @dd61409e | C++ | 5.1k | 488 (117) | 162 | 76/73/9 | 235/0 | 429 | 36 | CMake, CUDA optional | no | 0/0 |
| M6 | shadps4-emu/shadPS4 @6e1902d9 | C++ | 34.5k | 336 (13) | 141 | 65/47/29 | 61/0 | 257 | 2 | CMake, clang | no | 17/9 |
| M7 | jart/blink @a19571e9 | C | 7.6k | 78 (3) | 119 | 53/55/10 | 96/17 | 312 | 4 | Make (configure script) | no | 4/3 |
| M8 | halide/Halide @131e0b23 | C++ | 6.6k | 486 (127) | 116 | 11/15/2 + 88 wrapper | 12/24 | 119 | 0 | CMake, needs LLVM; runtime built as bitcode | yes (sid) | 21/40 |
| M9 | wolfpld/tracy @a62722b3 | C++ | 17.2k | 149 (9) | 112 | 49/51/5 | 260/6 | 373 | 0 | CMake / Meson | no | 8/15 |
| M10 | mavlink/qgroundcontrol @b9066477 | C++ | 5.2k | 421 (179) | 108 | 59/42/7 | 145/0 | 271 | 0 | CMake, Qt6, GStreamer | no | 2/16 |

Every selected program has a test directory and uses at least one non-seq_cst
order; the rlx and acquire/release columns are all non-zero. Debian status was
looked up on sources.debian.org under a guessed package name, so "no" means
"not found under that name".

### 3.3 Per-program notes: home-grown atomics, harness entry points, build risk, bug history

The "top files" lists come from `detail_top_files` in the CSV: own, non-test
files ranked by acquire/release-family tokens. Function names come from a
regex heuristic and can show macro names (`VLOG_WITH_PREFIX` and similar); check
them by hand before writing harnesses. Buildability was assessed from build
files and project documentation, not by building.

* **L1 Mooncake (KV-cache transfer/store for LLM serving).**
  * Top files:
    * `transfer-engine/.../efa_transport/efa_context.cpp` (needs EFA hardware)
    * `mooncake-store/src/hot_standby_service.cpp`
    * `transfer-engine/src/multi_transport.cpp`
    * `rdma_transport/worker_pool.cpp`
  * Isolable: `mooncake-store/include/mutex.h` (SpinLock) and the store's
    replication loop.
  * Risk: the transfer engine is RDMA/EFA-centric, so only the TCP transport
    and the store are testable without hardware (replacement rule (c) may
    apply).
  * Ground truth: `ef0f40cd2d` (SpinLock lacked acquire/release, 2026-05).
  * Note: Mooncake is an LLM-industry project and some recent commits look
    agent-authored, which bears on contamination.
* **L2 YugabyteDB.**
  * Top files: `yb/client/transaction.cc`, `yb/consensus/log.cc`,
    `yb/tablet/tablet_peer.cc`, `raft_consensus.cc`.
  * Isolable: `yb/util` lock-free structures (gtest-based), and
    `tablet/preparer.cc`.
  * Build: very heavy, with its own third-party toolchain. It already uses
    clang, so injecting `-fpass-plugin` through the toolchain flags is
    plausible but untested.
  * Ground truth: `8f9d006383` (PreparerImpl reordering, 2023).
* **L3 HHVM.**
  * Top files:
    * `runtime/base/concurrent-shared-store.cpp` (APC)
    * `runtime/vm/jit/mcgen-translate.cpp`
    * `util/slab-manager.h` (tagged-pointer lock-free stack)
    * `util/address-range.h`
  * Ground truth: `364bc62dcd` (compare-exchange orders in slab-manager and
    address-range, 2024). History is rich, including a sweeping 2024
    strengthening commit (`26b83878e5`).
  * Build: hard (bundled folly, many deps). HHVM also uses folly, a control
    library; only its own atomics count.
* **L4 gRPC (C-core).**
  * Top files: `lib/promise/mpsc.cc` (MPSC queue), `completion_queue.cc`,
    `event_engine/posix_engine/lockfree_event.cc`.
  * Isolable: `Mpsc` and `LockfreeEvent` have gtest unit tests.
  * Ground truth:
    * `f01a138e8b`: a CQ shutdown hang on ARM (2026-04). The flag was a plain
      `bool`, so C11Tester should see a data race.
    * `fb7ced6416` (2017; that file is gone, so it needs an old checkout).
* **L5 RocksDB.**
  * Top files: `memtable/write_buffer_manager.cc`,
    `db_impl_compaction_flush.cc`, `write_prepared_txn_db.cc`.
  * Isolable: `InlineSkipList`, which has concurrent-insert tests, as well as
    WriteThread and WriteBufferManager.
  * Build: easy.
  * History: many TSan-driven fixes. Commit-search hits are mostly refactors
    (`b3fdb9b3cc`).
* **L6 ArangoDB.**
  * Top files: `IResearchDataStore.cpp`,
    `lib/Containers/Concurrent/ThreadOwnedList.h`, `ApplicationServer.cpp`,
    `ServerState.cpp`, as well as `WorkStealingThreadPool.cpp` and
    `ReadWriteSpinLock.cpp`.
  * Ground truth: `ef52434a6a` (ThreadOwnedList, 2025) and `47a53688a0`
    (Thread stop, 2024).
  * Build: large.
* **L7 CatBoost.** Its atomics are in Yandex's shared `util/` and `library/`
  code. That code is home-grown to Yandex but shared with other Yandex
  projects; see section 8.
  * Isolable: `util/thread/lfqueue.h` (lock-free queue), `chunk_queue/queue.h`,
    and `future-inl.h`, each with `ut/` tests.
  * Ground truth: `e3b664c76a` (1 line, rated "unclear").
* **L8 ClickHouse.**
  * Top files: `SpillingHashJoin.cpp`, `ProfileEventsCounters.cpp`,
    `MemoryTracker.cpp`.
  * Ground truth: `d71f8329a1` (`removal_csn`, 2026-02) and `bd371cf5f3`
    (MemoryTracker publish/consume, 2026-09).
  * Build: clang-only, which suits the plugin, but very long. gtest unit
    tests exist under `src/*/tests/gtest_*`.
* **L9 DuckStation (PS1 emulator).**
  * Top files:
    * `core/cdrom_async_reader.cpp` (SPSC sector ring)
    * `util/media_capture.cpp`
    * `util/http_downloader.cpp`
    * `core/video_thread.cpp` (command FIFO)
  * Good isolable SPSC targets. No ordering fixes found by search.
  * Licence: CC BY-NC-ND (fine for research).
* **L10 V8.**
  * Top files: `sandbox/js-dispatch-table-inl.h`, `objects/tagged-field-inl.h`,
    `wasm/wasm-code-manager.h`, `sandbox/trusted-pointer-inl.h`.
  * Isolable: cppgc pieces (ObjectStartBitmap) with `test/unittests`.
  * Ground truth: `c055ccbcde` and `faa4a23b32` (cppgc ObjectStartBitmap,
    2026-05), and `68a0ee4aa9` (TracedNode release store, 2026-09).
  * Build: GN with bundled clang; plugin injection through `extra_cflags`.
    Heavy.
* **M1 Looking Glass (KVMFR client).**
  * Top files: `client/src/main.c`, `client/src/audio.c` (playback ring),
    `audiodevs/PipeWire/pipewire.c`, `client/src/usb_audio.c`.
  * Whole-program runs need a Windows guest with IVSHMEM, so the whole-program
    tier is infeasible; use the component tier (ring buffers, the audio clock
    hand-off).
  * The Windows `idd/` driver code is in the counts but is X-PLAT code. It
    accounts for 58 of S; S stays far above T without it.
* **M2 brpc.**
  * Top files: `brpc/rdma/srq_worker.cpp` (RDMA; skip), `brpc/socket.cpp`
    (lock-free write queue, versioned ref), `butil/resource_pool_inl.h`,
    `butil/object_pool_inl.h`.
  * Also isolable: `bthread/work_stealing_queue.h`, `execution_queue`, and
    `butil/containers/doubly_buffered_data.h`. All have gtest unit tests.
  * Build: moderate.
* **M3 KataGo.**
  * Top files: `search/searchnode.cpp` (child-pointer publication),
    `searchupdatehelpers.cpp`, `search.cpp`.
  * Ground truth: `e6c8b737dc` (2021).
  * Needs a neural-network backend; the Eigen CPU backend works without a GPU.
* **M4 PCSX2.**
  * Top files: `pcsx2/MTGS.cpp` (SPSC ring to the GS thread), `GSCapture.cpp`,
    `MTVU.cpp` (VU ring), `VMManager.cpp`.
  * Ground truth: `6fb7beb58a` (MTGS acquire/release, 2016; the code was later
    rewritten, so it may need the old checkout).
* **M5 fastllm.**
  * Top files: `devices/multicuda/multicudadevice.cpp`, `models/qwen3_5.cpp`,
    `models/deepseekv4.cpp`, `models/qwen4_exp_tp.cpp` (CPU thread
    tensor-parallel barrier).
  * Much of S is in CUDA-only paths, so the GPU risk (replacement rule (c)) is
    high. No commit history matched.
* **M6 shadPS4.**
  * Top files: `kernel/threads/pthread.cpp`, `kernel/threads/mutex.cpp` (HLE
    of guest pthreads and mutexes, with their own atomics), `font.cpp`.
  * Component tier only, because whole-program runs need PS4 game images.
* **M7 blink (x86-64 Linux emulator).**
  * Top files: `blink/jit.c` (lock-free JIT hook table), `uop.c`, `xadd.c`,
    `cmpxchg.c` (emulating guest atomics).
  * A whole-program run is feasible: run a small multithreaded static x86-64
    binary under blink, under C11Tester.
  * Open question: does guest-atomics emulation count as synchronization code?
* **M8 Halide.**
  * S is inflated by `runtime/runtime_atomics.h`, which defines wrappers. The
    real algorithms are `synchronization_common.h` (word_lock and a
    WebKit-style parking lot) and `thread_pool_common.h`.
  * Ground truth: `fbabe0603b` (word_lock strengthened after TSan reports,
    2018).
  * Isolable once the freestanding runtime build is reproduced with clang 21.
* **M9 Tracy.**
  * Top files: `public/client/TracyProfiler.cpp`, `server/TracyWorker.cpp`,
    `TracyLock.hpp`, `tracy_SPSCQueue.h`. The last appears to derive from
    rigtorp/SPSCQueue (*unverified*); if so, treat it as vendored.
  * The bundled moodycamel queue was excluded by rule V.
* **M10 QGroundControl.**
  * Top files: `VideoManager/GStreamer/HwBuffers/common/QGCRhiCapture.cc`,
    `Pipeline/RecordingBranch.cc` (snapshot and flag publication between
    GStreamer and Qt threads).
  * Needs a GStreamer runtime. Medium-hard harness.

## 4. Recommended final set

| Tier | Contents | Size | Purpose |
|---|---|---|---|
| **Main: large (L)** | L1–L10 above | 10 | real programs, mostly component harnesses plus the project's own MT tests |
| **Main: medium (M)** | M1–M10 above | 10 | more isolable programs; several have whole-program runs (blink, KataGo, brpc) |
| **G: ground truth** | the 30 mined fixes in section 5. 14 fall in 10 main-set programs; the other 16 are in 10 projects that are reserves or control | 30 bugs | detection rate on known, real, fixed memory-order bugs |
| **C: control** | folly, oneTBB, mimalloc, jemalloc, moodycamel concurrentqueue | 5 | false-positive rate and cost on well-tested libraries; folly and mimalloc also contribute tier-G fixes |
| **P: prior work** | Silo, Mabain, Iris, Firefox (SpiderMonkey) | 4 | continuity with the C11Tester ASPLOS'21 numbers (fail population rules) |
| **R: regression** | CDSChecker 7 kernels, GenMC `tests/correct/data-structures` (27), plus the C11-only subset of `correct/` and `wrong/` | about 30–300 | validate exhaustive mode against GenMC; not counted as "real code" |

For a paper limited to about 15–30 programs, the headline evaluation is the 20
main programs plus tier G. Report tiers C, P and R in a separate table or an
appendix.

Reserves, in order (from `decisions` in the CSV):

* **L:** RetroArch, OpenUSD, O3DE, Wazuh, MariaDB, MySQL, protobuf, 86Box,
  Serial-Studio, OrcaSlicer, ProxySQL, Perfetto, QEMU, ...
* **M:** HAProxy, Manticore Search, miniaudio, tbox, JoltPhysics, Filament,
  Swoole, Nebula, MangoHud, crossdesk, KeyDB, ...

Several attractive targets (QEMU's RCU, HAProxy's `mt_list`, OpenSSL's RCU,
Filament's JobSystem, JoltPhysics, Perfetto, llama.cpp's threadpool, FFmpeg
frame threading) are *not* in the main 20 under this protocol. Most of them
re-enter through tier G. Changing T, K or the stratum boundary to pull them in
*now*, before any tool run, is legitimate if the change is recorded and
justified. Changing it after seeing results is not.

## 5. Ground-truth tier G: protocol and pilot results

### 5.1 Protocol

1. **Candidate commits.** For every eligible and control project, list commits
   on the default branch whose message matches
   `memory[ _-]?order|ordering|barrier|acquire|release|relaxed|fence|weak(ly)?[- ]ordered|ARM|aarch64|POWER|ppc`
   **and** `fix|bug|race|missing|wrong|incorrect|crash|hang|deadlock|stall|strengthen|stricter|correct`.
   Exclude merge commits.
   * Authoritative implementation: `git log -E -i --grep=... --grep=... --all-match`
     on a full clone.
   * Pilot implementation (used here): GitHub commit search with the query
     `"memory order" OR memory_order OR "memory ordering" OR "memory barrier"`,
     followed by the regex filter. This covered 104 of the 112 eligible and
     control projects in this pilot and found 141 candidates in 47
     projects (`gt_auto` list).
2. **Diff filter.** Keep commits whose diff changes at least one line that
   matches the ordering regex (`memory_order|__ATOMIC_|std::atomic|_Atomic|fence|barrier|acquire|release|relaxed|seq_cst|volatile`)
   in an own, non-test, non-vendored file.
3. **Classification.** Two raters, working independently, assign each commit
   one of these classes:
   * *bug-likely*: the message or linked issue describes wrong behaviour, or
     the old code is incorrect under C11;
   * *perf*: a relaxation;
   * *refactor*;
   * *unclear*;
   * *out-of-scope*: GPU barriers, guest-ISA emulation, vendored code.

   Report Cohen's κ, and resolve disagreements by discussion with a log.
   Commits rated *perf* become **negative controls**: the relaxed (current)
   code should not be reported as buggy.
4. **Selection.** Take bug-likely commits by project rank (S), at most 2 per
   project, up to 30. Every bug-likely commit beyond the cap is still listed.
5. **Bug variant construction.**
   * (a) Revert the ordering hunks of the fix on the snapshot SHA if they
     apply cleanly.
   * (b) Otherwise build the fix's parent commit.
   * Record which of (a) or (b) was used. Build the fixed version as well, as
     a paired control.
6. **Harness.** As in section 2.6, written *without* reading the fix
   description by someone other than the person running the tool. If the
   harness author must know which component to target, they are told only the
   file name.
7. **Reporting.** Report the detection rate over all 30, split by mode (fuzz
   vs exhaustive), arm (agent vs non-agent) and fix date relative to the model
   cutoff, plus time to detection. Report undetected bugs with the reason:
   harness does not reach the code, beyond bounds, needs a mixed-size or
   hardware-specific model, or something else.

### 5.2 Pilot: 68 commits whose patches were downloaded and classified by one rater (provisional)

These are **provisional rater-1 labels**. The first 37 commits were picked by
reading commit-search lists; the next 31 came from the mechanical regex list.
The full protocol must be re-run with `git log` and two raters before the
paper uses it. All patches were fetched from `github.com/<repo>/commit/<sha>.patch`;
"files/lines" counts the own non-test files and the ordering-related lines
changed.

