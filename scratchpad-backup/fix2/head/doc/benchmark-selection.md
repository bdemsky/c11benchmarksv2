# Benchmark selection for the C11Tester + LLM-agent paper

Status: proposal, 2026-12-08. Author: Claude (sub-agent), for Brian Demsky.
Raw data: `doc/benchmark-candidates.csv` (one row per repository in the
population, 1024 rows).

Contents:

1. Goal and summary
2. Selection protocol (pre-registration text)
3. Result of applying the protocol: funnel and selected set
4. Recommended final set, by tier
5. Ground-truth tier: mined memory-order fixes
6. Comparison with prior benchmark sets
7. Bug datasets
8. Threats to validity
9. Open decisions
10. Reproduction notes, with the scanner in an appendix

## 1. Goal and summary

We want a benchmark set of real, widely used C/C++ programs. Each program
should contain non-trivial *home-grown* code using C11/C++11 atomics, or the
equivalent GCC builtins or wrappers, with non-seq_cst orderings. The program
must also be buildable on Linux x86-64 with clang 21 plus the C11Tester LLVM
pass. The paper's claim is about LLM agents finding concurrency bugs with
C11Tester, so the set must also defend against the charge of cherry-picking.

The protocol below defines the population by one fixed GitHub query. A
mechanical scanner (code in the appendix) computes an atomics score S for
every repository. Fixed, coded eligibility rules then filter the list, and
programs are chosen by rank within two size strata. Every rejected repository
is listed with its rejection code in the CSV.

We applied the protocol once, on 2026-12-08:

* population: 1024 repositories
* stage 1 (atomics threshold): see section 3
* eligible: 105
* selected: 10 large + 10 medium programs
* tiers: a ground-truth tier mined from fix commits, a small control group of
  well-tested concurrency libraries, a prior-work continuity tier, and a
  regression tier from the GenMC and CDSChecker kernels

What is verified and what is not:

* **Verified:** the counts come from the scans. The 68 pilot tier-G fix commits
  (section 5) were checked by reading their patch headers and diff statistics.
* **Not verified:**
  * Buildability with the plugin. Per instructions, nothing was built; the
    build system and difficulty were judged from build files and project
    knowledge.
  * Whether each tier-G fix is a real C11-level bug. That needs the two-rater
    step in section 5.
  * Debian packaging and star counts beyond the snapshot.
  * Anything the GitHub commit-search API does not index.

## 2. Selection protocol (to be fixed before any tool run)

The protocol has eight parts:

* 2.1 Population
* 2.2 Stage A: mechanical atomics scan
* 2.3 Stage B: eligibility screening
* 2.4 Stage C: stratified selection
* 2.5 Additional tiers
* 2.6 Harness protocol
* 2.7 Running the experiment and reporting results
* 2.8 What would change the protocol

Text in *italics* is a rationale, not part of the rule.

### 2.1 Population

P = all GitHub repositories returned on the snapshot date by the two queries
below. Search results are sorted by stars and paged; the API caps each query
at 1000 results, and both queries return fewer than that.

```
GET /search/repositories?q=language:C++ stars:>=5000 archived:false fork:false&sort=stars&order=desc&per_page=100&page=1..6
GET /search/repositories?q=language:C   stars:>=5000 archived:false fork:false&sort=stars&order=desc&per_page=100&page=1..5
```

The snapshot was taken on 2026-12-08 and returned 594 + 430 = 1024
repositories. The raw JSON responses are kept, and their name, language,
stars, created, pushed and description fields are copied into the CSV.

*Rationale:* stars ≥ 5000 is a public, mechanical proxy for "real users". The
GitHub primary-language label is mechanical too. Section 8 discusses its
blind spots, such as Firefox being labelled JavaScript.

### 2.2 Stage A: mechanical atomics scan (all 1024 repositories)

For each repository in P:

1. Download `https://codeload.github.com/<repo>/tar.gz/HEAD` and record the
   commit SHA embedded in the tarball (`git get-tar-commit-id`).
2. Extract the C/C++ sources and build files: `*.c *.cc *.cpp *.cxx *.h *.hh
   *.hpp *.hxx *.inl *.ipp *.tcc`, plus `CMakeLists.txt`, `meson.build`,
   `configure.ac`, Bazel, GN, SCons, xmake, premake, Makefiles, `.pro` and
   `.vcxproj` files.
3. Classify each source file:
   * **vendored** if its path matches the vendor regex
     `(^|/)(third[_-]?party|3rd[_-]?party|thirdparty|vendor|vendored|external|externals|extern|deps|contrib|subprojects|_deps|node_modules|submodules)(/|$)`,
     or its name is a known single-file copy of a concurrency library
     (`concurrentqueue.h`, `blockingconcurrentqueue.h`, `readerwriterqueue.h`,
     `readerwritercircularbuffer.h`, `atomicops.h`, `lightweightsemaphore.h`),
     or its path matches the repository's entry in the per-repository
     extra-vendor table (stage B, rule V).
   * **test** if a directory component contains `test`, `bench` or `fuzz`
     (case-insensitive), or the file name matches `*_test.*`, `*_unittest.*`,
     `*Test.*` or `test_*`.
   * **own** otherwise.
4. Strip comments from own, non-test files and count tokens with the fixed
   regular expressions in the appendix. The score is

   **S = A + W**, where:

   * A = the number of `memory_order_{acquire,release,acq_rel,consume}`
     tokens, their `memory_order::` forms, and `__ATOMIC_{ACQUIRE,RELEASE,ACQ_REL,CONSUME}`;
   * W = the number of project-wrapper ordering identifiers: identifiers
     containing `atomic`, `smp`, `barrier` or `fence` and ending in
     `acquire`, `release`, `acq_rel` or `relaxed`, such as
     `qatomic_load_acquire`, `ATOMIC_RELEASE`, `smp_store_release` and
     `mi_atomic_load_relaxed`;
   * B, recorded but **not** part of S, is the number of calls to weak barriers: `smp_rmb`, `smp_wmb`,
     `pg_read_barrier`, `pg_write_barrier` and `*_{read,write,load,store,acquire,release}_{barrier,fence}`.
     B was dropped from S before selection because it also matches garbage-collector write barriers
     (mruby, Scylla) that are not memory-ordering code.

   We also record, without using them for selection:

   * relaxed and seq_cst counts;
   * atomic RMW, load and store operation counts;
   * fences;
   * GCC `__atomic`/`__sync` builtins;
   * MSVC `Interlocked*` calls;
   * inline-asm atomics;
   * thread-creation sites;
   * TSan annotations;
   * includes of well-known concurrency libraries (folly, Boost.Lockfree and
     Boost.Atomic, ck, liburcu, TBB, libcds, moodycamel, absl synchronization,
     xenium);
   * own, test and vendored LOC (physical lines);
   * build systems detected;
   * the top atomic files.
5. **Stage-1 pass:** S ≥ T with **T = 20**.

*Rationale:* release/acquire-family orderings and weak barriers are where
weak-memory bugs live; relaxed-only counters and default seq_cst rarely
produce them. T = 20 is meant to exclude incidental use, a single flag or
reference count, while keeping medium-sized projects. Sensitivity at T = 10
and T = 50 is reported in section 3. Counting tokens is crude, and section 8
discusses it. The alternative, a semantic classification of each atomic, is
not mechanical.

### 2.3 Stage B: eligibility screening (all stage-1 survivors)

Rules are applied in this order. The first rule that fires is recorded as the
reason.

* **M1 (age):** the repository was created after snapshot − 2 years
  (2024-12-08). This is mechanical, from `created_at`. *A project needs a user
  base and a bug history; it also guards against new repositories with
  inflated stars.*
* **M2 (activity):** no push in the 12 months before the snapshot. This is
  mechanical, from `pushed_at`.
* **V (vendored-code correction):** if any of the top-5 atomic files is a
  vendored copy the path regex missed, add that path to the repository's
  extra-vendor regex, rescan, and re-apply stage 1. This is not an exclusion
  in itself. Examples: MySQL's `extra/`, Passenger's `vendor-modified/` and
  `vendor-copy/`, SuperCollider's `external_libraries/`. The table is
  `extra_vendor_regex` in the CSV.
* **X-OS:** an OS kernel, OS distribution, firmware, RTOS, bootloader or
  microcontroller SDK; that is, not a Linux user-space process.
* **X-PLAT:** no supported Linux x86-64 build of the concurrent code. This
  covers Windows-only, macOS-only, mobile-only, console-only, and emulators
  whose host must be ARM64.
* **X-HW:** the concurrent code needs GPUs, RDMA NICs or other special
  hardware to run.
* **X-STD:** an implementation of a language standard library, libc or
  compiler runtime. *Its atomics are the primitive being modelled.*
* **X-FORK / X-FAM:**
  * X-FORK: the project is a fork or repackaging of another project, and its
    atomic-heavy files are inherited from upstream.
  * X-FAM: the project is in the same family as a higher-ranked candidate
    (for example the ggml family, Godot/Redot, or Bitcoin/Dogecoin); only the
    highest-ranked member stays.
  * A fork whose atomic code is its own addition is *not* excluded; KeyDB's
    `fastlock` is an example.
* **CTRL (control pool, not excluded):** the project's main product is
  concurrency infrastructure: synchronization primitives, concurrent
  containers, task schedulers, or memory allocators for multi-threaded
  programs. Examples are folly, oneTBB, abseil, taskflow, mimalloc, jemalloc
  and tcmalloc. *These are the "widely used, well-tested libraries" whose
  atomics we do not count as home-grown. They form the control pool (2.5).*

Everything else is **eligible (E)**. Each E project also gets a free-text
domain label, which is used only for reporting.

### 2.4 Stage C: stratified selection

Split eligible projects by own LOC (non-vendored, tests included):

* **L (large):** ≥ 500,000 lines.
* **M (medium):** < 500,000 lines.

Within each stratum, rank by S, breaking ties by stars, and select the top
**10**. The next projects in each stratum are numbered reserves.

*Rationale:* ranking by S alone fills the set with multi-million-line code
bases. Those are good for "real programs", but harnessing them is expensive
and they hide the isolable components that make good C11Tester targets. Two
strata of 10 give 20 programs. That is four times C11Tester's original five
applications and is feasible at about 2–3 person-days per program for build
plus harness.

**Replacement rule.** An exclusion found during harness work replaces a
selected program by the next reserve in the same stratum *only* for these
pre-listed reasons:

* (a) the build cannot be made to work with clang 21 and the plugin within the
  time box (2 days);
* (b) the concurrent code runs only in separate processes, because C11Tester
  models threads, not `fork` with shared `mmap`;
* (c) the concurrent code needs hardware we do not have.

The replaced program and the reason are reported in the paper.

### 2.5 Additional tiers (each reported separately, never pooled with the main result)

* **G: known-bug ground truth.** Mined from history with the protocol in
  section 5, drawn from *all* eligible and control projects, not only the
  selected ones. It is capped at 2 fixes per project and 30 fixes in total,
  taken by project rank.
* **C: control.** The four highest-S control-pool projects with Linux builds
  (folly, oneTBB, mimalloc, jemalloc), plus moodycamel concurrentqueue, the
  most-starred single-purpose lock-free queue. Harnesses come from each
  library's own concurrent tests.
  * *Expected yield is near zero. This group measures false-positive rate and
    cost on code believed correct.*
* **P: prior-work continuity.** Silo, Mabain, Iris and the Firefox JS engine
  from the C11Tester paper. They fail the population criteria (section 6) and
  are kept only for comparison.
* **R: regression.** The CDSChecker kernels, plus the GenMC test-suite
  programs that use only C11 atomics and pthreads. They validate the
  exhaustive mode against GenMC's expected results.

### 2.6 Harness protocol (written before any C11Tester run)

1. **Targets.** For each selected program, the harness targets are the
   components containing the top-3 own, non-test files by S, as listed in the
   CSV (`top_atomic_files`). A component is the class or module that owns the
   atomic variables in that file. *Choosing targets by a mechanical
   ranking stops us steering towards components where we suspect bugs.*
2. **Harness source, in order of preference:**
   * (a) an existing multi-threaded unit or stress test in the project that
     exercises the component, used unmodified apart from a size reduction
     (fewer threads and iterations);
   * (b) a new harness from a fixed template: 2–3 threads, bounded
     operations, assertions taken only from the component's documented
     contract or header comments, with no knowledge of any tier-G fix in
     that component;
   * (c) for the whole-program tier, the project's own test binary or a
     canned workload.
3. **Authoring.** Harnesses are written by someone who does not run the
   tool, or by a separate LLM session with the fixed prompt (to be put in an
   appendix of the paper) and no access to C11Tester output.
4. **Freezing.** Each harness is committed and its hash recorded before the
   first tool run. Later changes are allowed only to fix harness bugs that
   the harness author confirms, and are logged together with the tool output
   that revealed them.
5. **Budgets.** Fixed per arm and per program: wall clock, number of tool
   invocations, and tokens for agent runs. The same budget applies to every
   program.

### 2.7 Running the experiment and reporting results

* **Arms per program:**
  * (A) an LLM agent with C11Tester, in fuzzing and exhaustive modes;
  * (B) the same agent with TSan only;
  * (C) the agent with no dynamic tool (code reading);
  * (D) C11Tester run non-agentically on the frozen harnesses.

  The agent prompt template is identical across programs.
* **Per program:** report build status, plugin issues (inline asm, processes,
  unsupported syscalls), harness LOC, executions explored, time, and every
  report, including zeros and failures.
* **Classification of each report:**
  * *confirmed bug*: acknowledged by maintainers, or reproduced and agreed by
    two authors with a C11-model trace;
  * *C11-only bug*: allowed by C11 but not observable on x86-64 or ARM; this
    is stated explicitly;
  * *benign/intended race*;
  * *false positive*, split into tool, harness and model-mismatch;
  * *unresolved*.
* **Tier G:** report the detection rate over *all* mined fixes, including the
  ones never detected, and split it by pre- and post-model-cutoff date.

### 2.8 What would change the protocol

Any change after the first tool run must be dated and listed in the paper,
with the set it would have produced under the original protocol.

## 3. Result of applying the protocol (snapshot 2026-12-08)

### 3.1 Funnel

| Step | Count | Notes |
|---|---|---|
| Population P | 1024 | 594 C++ and 430 C repositories |
| Scanned | 1024 | all; two very large tarballs (`Asuswrt-Merlin/asuswrt-merlin.ng`, `sebastianstarke/AI4Animation`) needed a retry |
| Stage 1 (S ≥ 20) | 184 | sensitivity: 237 pass at T=10, 111 at T=50, 70 at T=100 |
| M1 too young | 26 | many are 2025–2026 AI-era repositories with very high stars |
| M2 inactive | 1 | EASTL |
| X-OS | 19 | Linux and its forks, FreeBSD, SerenityOS, ReactOS, ESP-IDF, RT-Thread, firmware, ... |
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

| # | Project (S, decision) | Commit | Date | Non-test files / ordering lines changed | Subject (abridged) | Rater-1 note |
|---|---|---|---|---|---|---|
| 1 | kvcache-ai/Mooncake (1161, SELECTED L1) | [`ef0f40cd2d`](https://github.com/kvcache-ai/Mooncake/commit/ef0f40cd2d) | 12 May 2026 | 1 / 5 | [Store] Fix SpinLock memory order for weakly-ordered architectures (#2076) | SpinLock in mooncake-store/include/mutex.h lacked acquire/release on weakly ordered CPUs |
| 2 | yugabyte/yugabyte-db (1117, SELECTED L2) | [`8f9d006383`](https://github.com/yugabyte/yugabyte-db/commit/8f9d006383) | 11 Sep 2023 | 1 / 7 | [#18770] DocDB: Stricter memory order in PreparerImpl::Run to prevent re-ordering of instr | PreparerImpl::Run reordering |
| 3 | meta/folly (873, CONTROL POOL) | [`ff7ab9dbee`](https://github.com/meta/folly/commit/ff7ab9dbee) | 12 Jun 2021 | 1 / 13 | Fix ParkingLot memory ordering bug | ParkingLot memory ordering bug |
| 4 | meta/folly (873, CONTROL POOL) | [`1c320bc942`](https://github.com/meta/folly/commit/1c320bc942) | 3 Aug 2020 | 1 / 2 | Fix a memory ordering issue in Baton::timedWaitThread. | Baton::timedWaitThread |
| 5 | meta/hhvm (710, SELECTED L3) | [`364bc62dcd`](https://github.com/meta/hhvm/commit/364bc62dcd) | 24 Jun 2024 | 4 / 16 | Fix memory ordering for some compare_exchanges | compare_exchange orders in address-range / slab-manager |
| 6 | microsoft/mimalloc (490, CONTROL POOL) | [`444afa934f`](https://github.com/microsoft/mimalloc/commit/444afa934f) | 22 Jul 2020 | 1 / 2 | fix memory order for weak CAS, issue #130, thanks @mary3000! | weak CAS order (issue #130) |
| 7 | microsoft/mimalloc (490, CONTROL POOL) | [`a9a21f39d8`](https://github.com/microsoft/mimalloc/commit/a9a21f39d8) | 23 Jul 2020 | 1 / 4 | fix memory order for CAS failure, issue #130 | CAS failure order (issue #130) |
| 8 | grpc/grpc (388, SELECTED L4) | [`f01a138e8b`](https://github.com/grpc/grpc/commit/f01a138e8b) | 24 Apr 2026 | 1 / 14 | [Core] Fix completion queue shutdown race on weak memory models (ARM) (#41510) | completion-queue shutdown_called was a plain bool; hang on ARM (data race under C11) |
| 9 | grpc/grpc (388, SELECTED L4) | [`fb7ced6416`](https://github.com/grpc/grpc/commit/fb7ced6416) | 15 Feb 2017 | 1 / 5 | use correct memory barriers | ev_epoll_linux.c barriers (2017; file no longer exists, needs old checkout) |
| 10 | arangodb/arangodb (334, SELECTED L6) | [`47a53688a0`](https://github.com/arangodb/arangodb/commit/47a53688a0) | 13 Jun 2024 | 2 / 6 | Use correct memory order to properly synchronize with stopping thread (#21042) | Thread stop synchronization |
| 11 | arangodb/arangodb (334, SELECTED L6) | [`ef52434a6a`](https://github.com/arangodb/arangodb/commit/ef52434a6a) | 25 Jun 2025 | 1 / 2 | Fix load memory order (#21818) | ThreadOwnedList load order |
| 12 | lightvector/KataGo (307, SELECTED M3) | [`e6c8b737dc`](https://github.com/lightvector/KataGo/commit/e6c8b737dc) | 8 Jun 2021 | 1 / 2 | Fix bad memory order | search.cpp bad memory order |
| 13 | ClickHouse/ClickHouse (274, SELECTED L8) | [`d71f8329a1`](https://github.com/ClickHouse/ClickHouse/commit/d71f8329a1) | 28 Feb 2026 | 1 / 11 | Use acquire/release ordering for `removal_csn` to fix race in `isVisible` | removal_csn acquire/release to fix race in isVisible |
| 14 | ClickHouse/ClickHouse (274, SELECTED L8) | [`bd371cf5f3`](https://github.com/ClickHouse/ClickHouse/commit/bd371cf5f3) | 11 Sep 2026 | 1 / 7 | Publish the trace threshold with release, consume it with acquire | MemoryTracker trace threshold publish/consume |
| 15 | v8/v8 (243, SELECTED L10) | [`c055ccbcde`](https://github.com/v8/v8/commit/c055ccbcde) | 12 May 2026 | 3 / 2 | [cppgc] Fix memory ordering race in ObjectStartBitmap | cppgc ObjectStartBitmap memory ordering race |
| 16 | v8/v8 (243, SELECTED L10) | [`faa4a23b32`](https://github.com/v8/v8/commit/faa4a23b32) | 13 May 2026 | 1 / 2 | cppgc: Fix memory order for OSB store | cppgc OSB store order |
| 17 | PixarAnimationStudios/OpenUSD (222, RESERVE L2) | [`e5d204aa57`](https://github.com/PixarAnimationStudios/OpenUSD/commit/e5d204aa57) | 30 Aug 2016 | 1 / 2 | usd: Apply memory order to Usd_PrimData reference counting. | Usd_PrimData refcount memory order |
| 18 | MariaDB/server (206, RESERVE L5) | [`caa79081c3`](https://github.com/MariaDB/server/commit/caa79081c3) | 14 Oct 2019 | 3 / 24 | MDEV-20707: Missing memory barrier in parallel replication error handler in wait_for_prior | MDEV-20707 missing barrier in wait_for_prior_commit |
| 19 | MariaDB/server (206, RESERVE L5) | [`759deaa0a2`](https://github.com/MariaDB/server/commit/759deaa0a2) | 26 Jun 2021 | 5 / 13 | MDEV-26010 fixup: Use acquire/release memory order | MDEV-26010 acquire/release in buffer pool |
| 20 | PCSX2/pcsx2 (196, SELECTED M4) | [`6fb7beb58a`](https://github.com/PCSX2/pcsx2/commit/6fb7beb58a) | 2 Jul 2016 | 1 / 13 | MTGS: use acquire/release semantics for atomic operation | MTGS ring buffer acquire/release |
| 21 | mysql/mysql-server (177, RESERVE L6) | [`f26840f6a5`](https://github.com/mysql/mysql-server/commit/f26840f6a5) | 27 Mar 2025 | 2 / 6 | Bug#32679024 PURGE CAN REMOVE TOO MUCH BECAUSE OF MISSING FENCE | Bug#32679024 purge removes too much: missing fence (read view) |
| 22 | mysql/mysql-server (177, RESERVE L6) | [`09eefae206`](https://github.com/mysql/mysql-server/commit/09eefae206) | 19 Jun 2014 | 9 / 20 | Bug#11755438: Bug#47213: INNODB MUTEX/RW_LOCK SHOULD BE CONSCIOUS ABOUT MEMORY ORDERING OT | Bug#47213 InnoDB mutex/rw_lock memory ordering on non-Intel |
| 23 | halide/Halide (116, SELECTED M8) | [`fbabe0603b`](https://github.com/halide/Halide/commit/fbabe0603b) | 25 Apr 2018 | 1 / 7 | Strengthen memory ordering in word_lock per errors reports from ThreadSanitzer (TSan). It  | word_lock strengthen (TSan reports) |
| 24 | manticoresoftware/manticoresearch (97, RESERVE M2) | [`8da5ebecd4`](https://github.com/manticoresoftware/manticoresearch/commit/8da5ebecd4) | 1 Sep 2021 | 1 / 2 | fix memory ordering | sphinxrt.cpp memory ordering |
| 25 | manticoresoftware/manticoresearch (97, RESERVE M2) | [`f3b9bb1f45`](https://github.com/manticoresoftware/manticoresearch/commit/f3b9bb1f45) | 20 Jul 2020 | 3 / 8 | fix memory order for parallel processing | parallel processing memory order |
| 26 | qemu/qemu (84, RESERVE L13) | [`e8d3b1a25f`](https://github.com/qemu/qemu/commit/e8d3b1a25f) | 7 Apr 2015 | 1 / 3 | aio: strengthen memory barriers for bottom half scheduling | aio bottom-half barriers |
| 27 | audacity/audacity (74, RESERVE L15) | [`fcdfd68d73`](https://github.com/audacity/audacity/commit/fcdfd68d73) | 21 Jun 2018 | 1 / 6 | Stricter memory ordering in RingBuffer | RingBuffer stricter ordering |
| 28 | google/filament (69, RESERVE M6) | [`995bbd17ec`](https://github.com/google/filament/commit/995bbd17ec) | 20 Nov 2026 | 1 / 22 | utils: fix ThreadMap acquire/release ordering (#10867) | ThreadMap acquire/release |
| 29 | google/filament (69, RESERVE M6) | [`12fde30f31`](https://github.com/google/filament/commit/12fde30f31) | 26 Jun 2019 | 1 / 21 | better comments and potential fix for work-stealing dequeue | WorkStealingDequeue potential fix (2019) |
| 30 | RPCS3/rpcs3 (67, RESERVE L21) | [`e791678dfc`](https://github.com/RPCS3/rpcs3/commit/e791678dfc) | 28 Oct 2020 | 1 / 12 | atomic.cpp: fix memory ordering loads and release stores | atomic.hpp loads/release stores |

Not selected (cap reached, or not classed bug-likely):

- grpc/grpc `39bc63c88c` (26 Jul 2019): unclear. memory order of disconnect_error_ in client_channel (file since rewritten)
- ClickHouse/ClickHouse `e3b61a4ea7` (12 Apr 2023): unclear. number_mt memory order
- openssl/openssl `cd19b150f3` (17 Sep 2026): bug-likely. RCU (threads_pthread.c) acquire on CAS failure
- openssl/openssl `d296f96533` (15 Sep 2025): bug-likely. RCU memory order issue
- openssl/openssl `4a1a7fe5ce` (3 Mar 2025): bug-likely. RCU memory order on weakly ordered systems
- openssl/openssl `3bf273b21b` (17 Oct 2024): bug-likely. refcount.h ordering + TSan
- microsoft/mimalloc `b74caddcc1` (23 Jul 2020): bug-likely. acq_rel for atomic and/or (issue #130)
- microsoft/mimalloc `a468430772` (26 Jul 2020): bug-likely. strengthen bit operations, fences
- google/tcmalloc `1844ab05f0` (23 Nov 2020): bug-likely. missed wakeup in lock-free transfer cache
- google/tcmalloc `9f385356c3` (3 Nov 2020): bug-likely. strengthen memory order in transfer cache
- catboost/catboost `e3b664c76a` (31 May 2025): unclear. chunk_queue memory_order (1 line, bundled with include cleanup)
- MariaDB/server `1a1749e38c` (24 Nov 2016): perf. MDEV-11296 stalls on POWER8 (barrier placement; performance)
- MariaDB/server `70bc0a3ef4` (26 May 2015): unclear. MDEV-7658 AArch64 (os0sync macros; no explicit-order lines)
- mysql/mysql-server `145987997d` (19 Apr 2022): bug-likely. NDB mt.cpp missing barriers (Apple M1)
- mysql/mysql-server `d4e5370aeb` (20 Mar 2015): bug-likely. binlog LOG_STATE volatile, missing barriers
- mysql/mysql-server `1e7e87f727` (27 Mar 2019): unclear. sync0rw.cc AArch64 deadlock (no explicit-order lines in diff)
- PCSX2/pcsx2 `2693544faa` (5 Feb 2024): unclear. incorrect memory order argument (Vulkan device)
- FFmpeg/FFmpeg `1db03e952b` (12 Sep 2017): bug-likely. vp9 report_progress explicit order
- FFmpeg/FFmpeg `343e283399` (9 Dec 2016): unclear. pthread_frame progress orders ("better" orders)
- v8/v8 `68a0ee4aa9` (18 Sep 2026): bug-likely. TracedNode release store
- v8/v8 `022416d719` (26 Nov 2024): perf. relaxed CAS in Scavenger (relaxation)
- PixarAnimationStudios/OpenUSD `e13f34c9d0` (23 Feb 2026): perf. relaxed order for benign race (negative control)
- dolphin-emu/dolphin `d17341572d` (13 May 2021): bug-likely. DSP volatile flag to atomic
- google/perfetto `f086799e3b` (16 Nov 2018): unclear. profiling client default memory order replaced
- meta/rocksdb `b3fdb9b3cc` (14 Aug 2025): refactor. safer atomic APIs in memtable (68 lines)
- envoyproxy/envoy `8d34db7695` (9 Jul 2026): perf. relax ref-count orderings (negative control)
- ceph/ceph `8bcf327c64` (1 Jul 2025): bug-likely. mutex_debug data race (arm64 SIGBUS)
- ceph/ceph `966c78e18e` (5 Jan 2021): bug-likely. mutex_debug memory barrier
- meta/hhvm `26b83878e5` (28 May 2024): refactor. sweeping strengthening across 69 files
- meta/hhvm `7be465abde` (12 Aug 2025): vendored. third-party/thrift
- meta/hhvm `9a1819814a` (20 Apr 2026): vendored. third-party/folly
- meta/folly `015949ec03` (6 Aug 2020): bug-likely. ConcurrentHashMap SIMD ordering
- Snapchat/KeyDB `2ea5bf4f55` (24 May 2020): bug-likely. server.h order on weakly ordered CPUs
- Snapchat/KeyDB `718c31000e` (14 Mar 2021): bug-likely. refcounted strings order (sds.c)
- XRPLF/rippled `e923ec6d36` (4 Apr 2025): bug-likely. IntrusiveRefCounts CAS/wait orders
- XRPLF/rippled `bb529d0317` (26 Jan 2026): bug-likely. hang on ARM, atomic_flag
- RPCS3/rpcs3 `69422a2bb3` (2 Nov 2026): bug-likely. AArch64 atomic.hpp ordering
- wazuh/wazuh `10fd5ec8ad` (12 Nov 2026): perf. keep shutdown flag relaxed (negative control)

Negative controls (rated *perf*; the current, relaxed code should **not** be flagged): envoy `8d34db7695`, OpenUSD `e13f34c9d0`, wazuh `10fd5ec8ad`, v8 `022416d719`. Control-library fixes (folly, mimalloc, tcmalloc) count toward tier G but report them separately from fixes in application code.

Per-project candidate lists are in the CSV column `mined_fix_commits` (format `sha:class`). The mechanical regex list over eligible and control projects is `meta/gt_auto_elig.txt` in the scratch tree (141 commits in 47 projects). Its message filter is noisy (QEMU guest-ISA fixes, GPU barriers), which is why step 3 needs raters.

## 5A. Stage-B exclusions among the 184 stage-1 survivors

Every stage-1 survivor has a code and a one-line reason in `meta/codes.tsv`, reflected in the CSV columns `decision` and `exclusion_code`. The 839 stage-1 failures are in the CSV with `stage1=fail` and their S value. Grouped:

* **M1** (26): created after 2024-12-08 (under 2 years of history). boykopovar/AnyPS5; ly05010419/MacNativeGames; Niko1221/Strata; zortos293/Lichii; valentderah/totk-pc-recomp; DeusData/codebase-memory-mcp; alibaba/zvec; Eglantine-Community/Eglantine; Edge0-AI/Edge0; RunanywhereAI/runanywhere-sdks; lynx-family/lynx; JustVugg/colibri; KytyPS5/KytyPS5; Revivedx/SavageWindRecomp; mg-chao/snow-shot; Likely7/Veyra-NRVideo; deepseek-ai/3FS; geo-tp/ESP32-Bit-Pirate; jhaizhou-ops/d2r-mobile; crosspoint-reader/crosspoint-reader; lemonade-sdk/lemonade; FULU-Foundation/OrcaSlicer-bambulab; KernelSU-Next/KernelSU-Next; AFK-surf/xnulinux; google-ai-edge/LiteRT-LM; TwilitRealm/dusklight.
* **M2** (1): no push in 12 months. electronicarts/EASTL.
* **X-OS** (19): kernel, firmware or OS tree; atomics follow kernel or hardware models (LKMM, MMIO), not user-space pthreads. torvalds/linux; raspberrypi/linux; microsoft/WSL2-Linux-Kernel; ravynsoft/ravynos; SerenityOS/serenity; FastLED/FastLED; freebsd/freebsd-src; espressif/arduino-esp32; esphome/esphome; espressif/esp-idf; Atmosphere-NX/Atmosphere; raspberrypi/pico-sdk; RT-Thread/rt-thread; BruceDevices/firmware; reactos/reactos; NVIDIA/open-gpu-kernel-modules; 78/xiaozhi-esp32; portapack-mayhem/mayhem-firmware; Asuswrt-Merlin/asuswrt-merlin.ng.
* **X-PLAT** (12): cannot run in Linux x86-64 user space. AlkaidLab/foundation-sunshine (Windows-focused fork of Sunshine (README: host is Windows only)); x64dbg/x64dbg (Windows debugger); optiscaler/OptiScaler (Windows/DX12 only); duixcom/Duix-Mobile (iOS/Android SDK); ptitSeb/box64 (x86-64 emulator for ARM64/RISC-V/LoongArch hosts); microsoft/PowerToys (Windows only); FEX-Emu/FEX (x86 emulator for ARM64 hosts); doitsujin/dxvk (built as Windows PE DLLs for Wine); microsoft/react-native-windows (Windows only); weolar/miniblink49 (Windows browser kernel (also vendored V8/Chromium copies)); xenia-project/xenia (Windows-primary emulator (Linux build experimental)); microsoft/microsoft-ui-xaml (Windows UI framework).
* **X-HW** (2): concurrent code needs GPU hardware. NVIDIA/nccl (multi-GPU collectives; concurrency requires GPUs/NICs); NVIDIA/cutlass (CUDA kernels).
* **X-STD** (3): compiler or standard library (would test the toolchain, not an application). gcc-mirror/gcc (compiler/toolchain; atomics are in libstdc++/libatomic/libgomp runtime and testsuite); jart/cosmopolitan (libc implementation and toolchain); microsoft/STL (C++ standard library implementation (MSVC)).
* **X-FORK** (2): fork or repackaging of other code. klzgrad/naiveproxy (repackaged Chromium network stack; atomic code is Chromium's base/); alibaba/AliSQL (MySQL branch; InnoDB atomics inherited from MySQL).
* **X-FAM** (7): same code family as a higher-S member; only the highest-S member stays. ggml-org/whisper.cpp (ggml family; llama.cpp ranks higher); ggml-org/ggml (ggml family; llama.cpp ranks higher); bambulab/BambuStudio (PrusaSlicer/BambuStudio/OrcaSlicer family; OrcaSlicer ranks higher); Tiiny-AI/PowerInfer (llama.cpp derivative; llama.cpp ranks higher); wangyu-/UDPspeeder (shares common code with wangyu-/udp2raw (same author), which ranks higher); Redot-Engine/redot-engine (Godot fork; godotengine/godot ranks higher); azerothcore/azerothcore-wotlk (TrinityCore derivative; TrinityCore ranks higher).
* **CTRL** (7): concurrency infrastructure library, moved to the control pool. meta/folly (general-purpose foundation/concurrency library); microsoft/mimalloc (memory allocator (concurrency infrastructure library)); uxlfoundation/oneTBB (concurrency/parallelism library); jemalloc/jemalloc (memory allocator (concurrency infrastructure library)); abseil/abseil-cpp (foundation library with synchronization primitives); taskflow/taskflow (task-parallel (work-stealing) library); google/tcmalloc (memory allocator (concurrency infrastructure library)).

## 6. Comparison with benchmark sets used by related work

Summary: every prior weak-memory tool was evaluated mainly on small
data-structure or lock kernels (tens to hundreds of lines, harness included).
Only a handful of real programs appear: Silo, GDAX, Iris, Mabain and Firefox
(C11Tester), Firefox and Chromium (tsan11), Linux qspinlock and lockref
extracts (RCMC, Mixer, VSync, Dartagnan), and a few lock implementations
(VSync). The C11Tester paper says outright that no standard benchmark suite of
real applications using C/C++ atomics exists. The literature review was done by
a sub-agent from paper PDFs and project pages; entries marked *unverified*
could not be checked against the source.

| Benchmark set | What it is | Weak memory? | Meets our criteria? | Overlap with our set |
|---|---|---|---|---|
| CDSChecker (OOPSLA'13) | 8 kernels with hand-written drivers: Chase-Lev deque, SPSC queue, barrier, Dekker+fences, MCS lock, MPMC queue, M&S queue, Linux rwlock. Found a real bug in the published C11 Chase-Lev deque. | yes (C11) | No: kernels, not programs with users | none; keep as tier R (regression) |
| C11Tester (ASPLOS'21) | (a) CDSChecker kernels (tsan11 versions); (b) 2 injected bugs (seqlock, rwlock); (c) apps: GDAX order book (uses libcds skiplist), Iris logger (`test_lfringbuffer`), Mabain KV store (`mb_multi_thread_insert_test`), Silo, Firefox 50 JS engine (JSBench). | yes | Mostly no. Silo: 405 stars, last push 2017 (fails M2). Mabain: 48 stars. Iris: 6 stars. GDAX order book: 39 stars, and its lock-free part is libcds, so it is delegated rather than home-grown. Firefox: meets the spirit (home-grown `mozilla::Atomic`, huge user base), but GitHub labels the mirror `mozilla-firefox/firefox` as JavaScript, so the C/C++ language query does not find it. | none in population; proposed continuity tier P |
| tsan11 (POPL'17), tsan11rec (PLDI'19) | litmus tests, CDSChecker tests, Firefox, Chromium; tsan11rec adds small buggy apps and game replays (Zandronum, QuakeSpasm); the exact small-app list is *unverified* | tsan11 yes | Firefox/Chromium yes in spirit; both are outside the language-filtered population | none |
| Nidhugg (TACAS'15 and later) | SV-COMP pthread kernels and extracts (`apr_1`, `apr_2`, `pgsql`, `parker`) | TSO/PSO/POWER | No | none (the `apr_*` extracts are in GenMC `tests/cooking`) |
| RCMC/GenMC/HMC/TruSt/Mixer (POPL'18, CAV'19/'21, ASPLOS'20, POPL'22, POPL'25) | synthetic kernels (`lastzero`, `indexer`, `casrot`, ...), CDSChecker-derived structures, Linux qspinlock (RCMC), lockref (Mixer), crossbeam flat-combining queue (GenMC CAV'21, which found a real ordering bug; Rust code) | yes | No: kernels or kernel extracts | none |
| GenMC test suite (local checkout `/home/bdemsky/mc/ref/genmc/tests`) | 485 test directories with 923 C/C++ files. `correct/` holds litmus (117), synthetic (57), saver (50), infr (49), lapor (35), data-structures (27: Chase-Lev, M&S queue, Treiber, qspinlock, seqlock, ticket/MCS/TTAS locks, FreeBSD `buf_ring`, musl-style mutex, ...) and others. `wrong/` holds racy (28), fs (26), lkmm (16), memory (15) and others. `cooking/` holds work in progress. | yes (RC11, IMM, LKMM, SC, ...) | No (kernels) | none; use as tier R |
| VSync (ASPLOS'21) | synchronization primitives from seL4, CertiKOS, musl, DPDK, Concurrency Kit, Linux. Found a missing barrier in the DPDK 20.05 MCS lock (fixed upstream) and a Huawei OS MCS bug, and rediscovered a qspinlock bug. | yes (IMM/ARM) | Primitives only. DPDK (4.5k stars) is just under our popularity threshold. | DPDK MCS fix: candidate for tier G addendum |
| Dartagnan | litmus tests, Linux qspinlock, CNA lock; the full benchmark list is *unverified* | yes (LKMM, ARM, ...) | No | none |
| PERIOD (ICSE'22) / SCTBench / ConVul | 36 SCTBench programs plus 10 ConVul CVE models; pthreads, sequential consistency only | no | No (SC data races, no atomics ordering) | none |
| RaceBench (AsiaCCS'23) | 1,500 *injected* bugs in 15 PARSEC/SPLASH-2 programs | no | No | none |
| DataRaceBench | OpenMP micro-kernels | no | No | none |
| SV-COMP ConcurrencySafety | `pthread*`, `pthread-wmm` (TSO/PSO/POWER litmus), `ldv-races`, `goblint-regression`; exact membership *unverified* | partly (not C11 orders) | No | none |
| LLM papers: REINS (arXiv 2610.13421), ConCovUp (arXiv 2605.09573), BMC-Agent (arXiv 2605.21434), CLOVER (arXiv 2504.00521), concurrency-agent (course project) | REINS: SCTBench, ConVul, RaceBench; it also found new bugs in NSPR and SpiderMonkey. ConCovUp: 9 C/C++ libraries (c-ares, curl, libuv, cJSON, concurrentqueue, zlib, libsodium, spdlog, zlog). The others are SV-COMP-like or interrupt-driven code. | none handles C11 weak memory | ConCovUp's libraries are in or near our population, but all except concurrentqueue fall below the atomics threshold (libuv S=11; curl, spdlog low) | concurrentqueue is in our control pool |

Conclusion for the paper: no prior C11 weak-memory evaluation used a
population-defined set of real programs. Our set and the prior kernel suites do
not overlap at all, and this gap is itself worth stating. We recommend keeping
two small, clearly separated comparison tiers:

* **Tier R (regression and validation):** the CDSChecker kernels plus the GenMC
  `tests/correct` and `tests/wrong` programs that use only C11 atomics and
  pthreads, with no LKMM, fs or custom GenMC intrinsics. They validate the new
  exhaustive mode (its execution counts and verdicts should match GenMC's
  `expected.rc11.*`) and let readers compare with GenMC and CDSChecker numbers.
  They are not evidence about real code.
* **Tier P (prior-work continuity):** Silo, Mabain, Iris and Firefox's
  SpiderMonkey/XPCOM atomics (and GDAX only if the libcds part is counted as
  library). Report them separately and state that they fail the population
  criteria.

## 7. Datasets of real C/C++ concurrency bugs, and how to use reverted fixes

No public dataset of *memory-order / atomics* bugs in C/C++ exists that we
could find. Closest resources:

| Resource | Language | Content | Atomics / memory order? | Use for us |
|---|---|---|---|---|
| Lu et al., "Learning from Mistakes", ASPLOS'08 | C/C++ | 105 bugs from MySQL, Apache, Mozilla, OpenOffice (a study, not runnable) | no | taxonomy only |
| SCTBench (PPoPP'14 / TOPC'16) | C/C++ | about 50 runnable pthread programs | no (SC) | none |
| ConVul (FSE'19) | C | 10 CVE concurrency vulnerabilities as small models | no | none |
| RaceBench (AsiaCCS'23) | C | 1,500 injected bugs in PARSEC/SPLASH-2 | no | none |
| DataRaceBench | C/C++/Fortran (OpenMP) | micro-kernels | no | none |
| SV-COMP ConcurrencySafety | C | verification tasks, including `pthread-wmm` | litmus-style only | none |
| BugsC++ (ASE'23 demo), Defects4C (2025) | C/C++ | 209 and 248+102 bugs; no concurrency category listed | not found | could be grepped for concurrency fixes (not done) |
| ConcurBugBench (Columbia DAPLab, in progress) | Go/Rust/C/C++ | about 200 real bugs with oracles | unknown, not released | watch |
| OFence (EuroSys'23) | C (Linux kernel) | 12 barrier-ordering bugs fixed upstream | yes, but kernel barriers | kernel: not runnable under C11Tester |
| Razzer / KRace / Snowcat | C (kernel) | kernel data races | no | none |
| "Understanding Atomics and Memory Ordering Issues in Real-World Rust Software" (IEEE; venue *unverified*) | Rust | 2,883 atomic uses; 15 bugs | yes | methodology template for a C/C++ study |
| JaConTeBe (Java), GoBench (Go) | other languages | real concurrency bugs | n/a | design analogues |

So the ground-truth tier has to be mined. Section 5 gives the protocol and a
68-commit pilot. Mining it fully over all 105 eligible projects
(plus the control pool) would itself be a small empirical study of C/C++
memory-order bugs, a gap the related work also points to.

## 8. Threats to validity and known limitations of this selection

1. **Population definition.**
   * GitHub's primary-language label excludes C/C++-heavy projects labelled
     otherwise: Firefox is labelled JavaScript, Chromium is not hosted there,
     and some mirrors are archived. Projects hosted elsewhere (GitLab,
     sourcehut, kernel.org, Savannah) are missed.
   * Stars measure popularity, not deployment. Some ≥5000-star repositories
     are young AI-era projects; the M1 age rule removes them, but star
     inflation can still affect older repositories.
   * A Debian-popcon-based population is a robustness check we did not run.
     Debian packaging is recorded for some candidates.
2. **Lexical metric.** S counts tokens, not semantics.
   * *Undercounts:* projects whose atomics wrappers carry no ordering word in
     their names. PostgreSQL's `pg_atomic_*` is an example, though
     barrier-style wrappers such as `pg_write_barrier`/`smp_wmb` are counted
     as weak barriers. Projects using inline-asm atomics are also undercounted.
   * *Overcounts:* projects that *define* wrapper libraries (for example
     `retro_atomic.h` in RetroArch, `runtime_atomics.h` in Halide, Windows
     atomics shims in tbox), and statistics counters.
   * Test and vendored code are excluded by path rules. These rules miss
     oddly named directories, which is why the extra-vendor table exists and
     was applied to every repository that showed the problem in its top-5
     files. We checked only the top-5 files of stage-1 survivors, not deeper.
   * Wrapper and barrier tokens can also match unrelated identifiers. We
     spot-checked this on the shortlisted projects only.
3. **Undercounted "home-grown" judgement.** Some projects inherit atomics code
   from a sibling project by the same organisation: catboost and YDB share
   Yandex `util/`, and haproxy's `include/import/` holds the author's own
   libraries. We counted that as home-grown; another reader might not.
4. **Selection by size.** Ranking by absolute S favours large code bases (the
   stated preference) and some domains, such as emulators and databases. The
   L/M strata limit this but do not remove it. Report the domain mix.
5. **LLM training contamination.**
   * Popular repositories and their fix commits are probably in the training
     data of the agent under test.
   * Mitigations:
     - Give the agent a source tarball without `.git` and without changelogs
       or NEWS.
     - Report fixes dated after the model's training cutoff separately. Many
       tier-G candidates are from 2026.
     - Include mutation-injected bugs that cannot be memorised.
     - Ask the agent to justify each bug with an execution trace from the tool
       rather than with prior knowledge.
6. **Ground truth from reverted fixes.**
   * Reverting into a newer tree can interact with later code.
   * Some "fixes" fix bugs that only appear on hardware weaker than the C11
     model allows, or are defensive. These we classify as "no C11-level bug"
     if two raters agree after reading the fix.
   * The C11 model also forbids some behaviours real hardware never exhibits,
     and allows some (load-buffering, OOTA-free variants) that hardware never
     shows. A detected bug may therefore be "real under C11, not observable on
     x86". Report this per finding.
7. **Tool coverage.**
   * The LLVM pass instruments IR-level atomics: C11/C++11 atomics,
     `__atomic_*`/`__sync_*` builtins and volatile accesses. It does not
     instrument inline-asm atomics or barriers (column `inline_asm_atomic`;
     QEMU, haproxy, jemalloc and others have optional asm paths), atomics in
     uninstrumented prebuilt libraries, or cross-process shared memory (fork
     plus `mmap`).
   * Projects relying on these need configuration to select the C11 path, or
     are partially untestable. Record this per program.
8. **Harness bias.** The pre-registration, frozen harnesses and fixed
   templates in section 2.6 are the main defence. Report harness LOC and
   authorship.
9. **Reproducibility of the GitHub search.**
   * Search results drift over time and the search API caps results. The
     result was saved as JSON, and the full list with SHAs is in the CSV.
   * Anonymous GitHub git fetches were rate-limited during this run, so all
     scans used `codeload` tarballs of the default branch HEAD. The scan
     records the SHA of each tarball.
   * The commit-message counts come from GitHub's commit search index, which
     covers the default branch only and is approximate. The authoritative
     protocol is `git log --grep` on a full clone, which we could not run
     here.

## 9. Open decisions for the author

1. **Threshold and strata.** T=20, the 500 KLOC boundary and 10+10 are our
   proposals. Fix them, or change them, *before* looking at any C11Tester
   results, and record the decision date.
2. **Allocators.** Allocators (mimalloc, jemalloc, tcmalloc, gperftools) are in
   the control pool because they are concurrency infrastructure. You may
   prefer them in the main pool, since their atomics are home-grown and they
   are applications of sorts. They have a rich fix history (tier G entries
   exist for mimalloc and tcmalloc).
3. **Control group: yes or no.** We recommend a small one (folly, oneTBB,
   taskflow, mimalloc, plus concurrentqueue, which falls just below T on
   non-test code) to measure the false-positive rate and the cost on code
   believed correct. Expected yield is near zero. A finding there would be
   notable, but that expectation is part of what the group tests.
4. **Firefox continuity.** Firefox was in the C11Tester paper but is excluded
   by the language filter. Decide whether to keep it as tier P (recommended,
   reported separately) or to drop prior apps entirely.
5. **Exclusion judgements to double-check.**
   * MariaDB vs MySQL counted as different families.
   * KeyDB vs Redis counted as different families.
   * Repositories whose S fell sharply when the test regex was broadened
     (TDengine to 0, LevelDB to 13): confirm that this is the intended treatment
     of in-tree test tools.
   * Wrapper-definition inflation: Halide (`runtime_atomics.h`) and possibly
     others score partly on wrapper *definitions* rather than uses.
   * Mooncake's RDMA dependence.
   * Whether emulators' guest-atomic implementations (blink `cmpxchg.c`,
     `xadd.c`) count as synchronisation code.
6. **Who writes the harnesses**: a human not running the tool, or a separate
   LLM session with the fixed prompt. The second is cheaper and arguably
   fairer for an LLM paper, but must be disclosed.
7. **Upstream reporting policy.** Decide in advance whether new bugs are
   reported upstream, and wait for maintainer confirmation before counting
   them as "confirmed". Report unconfirmed findings as such.
8. **Model cutoff.** Fix the cutoff date used to split tier-G results into
   pre- and post-cutoff fixes.
9. **Second population.** Decide whether to run a second population (Debian
   popcon top-N source packages written in C/C++, or vcpkg/Conan ports) as a
   robustness check.

## Appendix A. Scanner source (scan_tree.py, verbatim)

The scan ran on GitHub codeload tarballs of each default branch on 2026-12-08. The SHA comes from `git get-tar-commit-id` and is in the CSV. Driver: download the tarball, extract it, set `EXTRA_VENDOR` from Appendix B, run `python3 -I scan_tree.py <repo> <dir>`. S = `nt_sync_mo + nt_wrapper_mo`.

```python
#!/usr/bin/env python3
"""Mechanical atomics scan of a checked-out source tree.
Usage: scan_tree.py <repo_name> <tree_dir>  -> prints one JSON line.
All regexes are fixed and listed here so the scan is reproducible."""
import json, os, re, sys, collections

SRC_EXT = {'.c', '.cc', '.cpp', '.cxx', '.c++', '.h', '.hh', '.hpp', '.hxx', '.h++', '.inl', '.ipp', '.tcc'}
VENDOR_DIR = re.compile(r'(^|/)(third[_-]?party|3rd[_-]?party|thirdparty|vendor|vendored|external|externals|extern|deps|contrib|subprojects|_deps|node_modules|submodules)(/|$)', re.I)
# single-file copies of well-tested concurrency libs, counted as vendored wherever they live
VENDOR_FILE = re.compile(r'(^|/)(concurrentqueue\.h|blockingconcurrentqueue\.h|lightweightsemaphore\.h|readerwriterqueue\.h|readerwritercircularbuffer\.h|atomicops\.h)$')
EXTRA = os.environ.get('EXTRA_VENDOR')
EXTRA_RE = re.compile(EXTRA) if EXTRA else None
TEST_DIR = re.compile(r'(?i)(^|/)[^/]*(?:test|bench|fuzz)[^/]*/|(?:_test|_tests|_unittest|-test|Test|Tests)\.(?:c|cc|cpp|cxx|h|hpp)$|(^|/)test_[^/]*$')

PATS = {
    # declarations / types
    'std_atomic_decl': r'\bstd::atomic\s*<|\bstd::atomic_(?:bool|int|uint|size_t|flag|llong|ullong|long|ulong|intptr_t|uintptr_t)\b|\batomic\s*<',
    'c11_atomic_decl': r'\b_Atomic\b|\batomic_(?:int|uint|bool|long|ulong|llong|ullong|size_t|intptr_t|uintptr_t|flag)\b',
    # operations
    'member_rmw': r'[.>]\s*(?:compare_exchange_weak|compare_exchange_strong|fetch_add|fetch_sub|fetch_or|fetch_and|fetch_xor|exchange|test_and_set)\s*\(',
    'member_ldst_explicit': r'[.>]\s*(?:load|store)\s*\(\s*[^;]*?memory_order',
    'c11_ops': r'\batomic_(?:load|store|exchange|compare_exchange_weak|compare_exchange_strong|fetch_add|fetch_sub|fetch_or|fetch_and|fetch_xor|flag_test_and_set|flag_clear)(?:_explicit)?\s*\(',
    'gcc_atomic_builtin': r'\b__atomic_[a-z_]+\s*\(',
    'gcc_sync_builtin': r'\b__sync_[a-z_]+\s*\(',
    'msvc_interlocked': r'\bInterlocked[A-Z]\w*\s*\(',
    'fence': r'\b(?:std::)?atomic_thread_fence\s*\(|\b__atomic_thread_fence\s*\(|\b__sync_synchronize\s*\(|\bmfence\b|\bsmp_[rw]?mb\s*\(',
    # memory orders
    'mo_relaxed': r'memory_order_relaxed|memory_order::relaxed|__ATOMIC_RELAXED',
    'mo_consume': r'memory_order_consume|memory_order::consume|__ATOMIC_CONSUME',
    'mo_acquire': r'memory_order_acquire|memory_order::acquire|__ATOMIC_ACQUIRE',
    'mo_release': r'memory_order_release|memory_order::release|__ATOMIC_RELEASE',
    'mo_acq_rel': r'memory_order_acq_rel|memory_order::acq_rel|__ATOMIC_ACQ_REL',
    'mo_seq_cst': r'memory_order_seq_cst|memory_order::seq_cst|__ATOMIC_SEQ_CST',
    # threading
    'mo_wrapper': r'\b[A-Za-z_]*(?:atomic|ATOMIC|Atomic|smp|SMP|barrier|BARRIER|fence|FENCE)[A-Za-z_]*?_?(?:acquire|release|acq_rel|relaxed|ACQUIRE|RELEASE|ACQ_REL|RELAXED|Acquire|Release|Relaxed|AcqRel)\b(?<!memory_order_acquire)(?<!memory_order_release)(?<!memory_order_relaxed)(?<!memory_order_acq_rel)(?<!__ATOMIC_ACQUIRE)(?<!__ATOMIC_RELEASE)(?<!__ATOMIC_RELAXED)(?<!__ATOMIC_ACQ_REL)',
    'weak_barrier': r'\b(?:smp_[rw]mb|pg_read_barrier|pg_write_barrier|[A-Za-z_]*(?:read|write|load|store|acquire|release)_(?:barrier|fence)|[A-Za-z_]*_(?:rmb|wmb))\s*\(',
    'inline_asm_atomic': r'\b(?:__)?asm(?:__)?\s*(?:volatile|__volatile__)?\s*\([^;]*?\b(?:lock\b|xchg|cmpxchg|xadd|mfence|lfence|sfence|dmb|dsb|ldrex|strex|ldaxr|stlxr|ldxr|stxr|sync\b|lwsync)',
    'threads': r'\bpthread_create\s*\(|\bstd::j?thread\b|\bthrd_create\s*\(|\buv_thread_create\s*\(',
    # pattern hints
    'hint_lockfree': r'lock[-_ ]?free|wait[-_ ]?free|\bABA\b|hazard[_ ]?pointer|\bepoch\b|\bRCU\b|\brcu_|seqlock|\bseq_?lock|spin_?lock|work[-_ ]?steal|ring_?buffer|\bSPSC\b|\bMPMC\b|\bMPSC\b',
    'tsan_annot': r'__tsan_|TSAN_|ThreadSanitizer|__has_feature\s*\(\s*thread_sanitizer|ANNOTATE_HAPPENS',
}
LIB_INC = {
    'folly': r'#\s*include\s*[<"]folly/',
    'boost_lockfree': r'#\s*include\s*[<"]boost/lockfree',
    'boost_atomic': r'#\s*include\s*[<"]boost/atomic',
    'concurrencykit': r'#\s*include\s*[<"]ck_',
    'liburcu': r'#\s*include\s*[<"]urcu',
    'tbb': r'#\s*include\s*[<"](?:oneapi/)?tbb/',
    'libcds': r'#\s*include\s*[<"]cds/',
    'moodycamel': r'#\s*include\s*[<"][^">]*(?:concurrentqueue|readerwriterqueue)\.h',
    'abseil_sync': r'#\s*include\s*[<"]absl/synchronization',
    'crossbeam_like_xenium': r'#\s*include\s*[<"]xenium/',
}
CRE = {k: re.compile(v) for k, v in PATS.items()}
LRE = {k: re.compile(v) for k, v in LIB_INC.items()}
OPS = ['member_rmw', 'member_ldst_explicit', 'c11_ops', 'gcc_atomic_builtin', 'gcc_sync_builtin', 'msvc_interlocked', 'fence']
MOS = ['mo_relaxed', 'mo_consume', 'mo_acquire', 'mo_release', 'mo_acq_rel', 'mo_seq_cst']

def strip_comments(s):
    s = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S)
    return re.sub(r'//[^\n]*', ' ', s)

def main():
    name, root = sys.argv[1], sys.argv[2]
    own = collections.Counter(); ownnt = collections.Counter(); ven = collections.Counter(); libs = collections.Counter()
    loc_own = loc_ven = loc_test = nfiles = 0
    perfile = []
    build = set(); has_tests = False
    for dp, dns, fns in os.walk(root):
        dns[:] = [d for d in dns if d != '.git']
        for fn in fns:
            p = os.path.join(dp, fn); rel = os.path.relpath(p, root)
            low = fn.lower()
            if fn == 'CMakeLists.txt': build.add('cmake')
            elif fn == 'meson.build': build.add('meson')
            elif fn in ('configure.ac', 'configure.in'): build.add('autotools')
            elif fn in ('BUILD', 'BUILD.bazel', 'WORKSPACE', 'MODULE.bazel'): build.add('bazel')
            elif fn == 'BUILD.gn': build.add('gn')
            elif fn in ('SConstruct',): build.add('scons')
            elif fn == 'build.zig': build.add('zig')
            elif fn == 'xmake.lua': build.add('xmake')
            elif low.startswith('premake'): build.add('premake')
            elif fn in ('Makefile', 'GNUmakefile', 'Makefile.am'): build.add('make')
            elif low.endswith('.pro'): build.add('qmake')
            elif low.endswith('.vcxproj'): build.add('msvc')
            ext = os.path.splitext(fn)[1].lower()
            if ext not in SRC_EXT: continue
            try:
                if os.path.getsize(p) > 4_000_000: continue  # generated blobs
                raw = open(p, 'r', errors='replace').read()
            except OSError:
                continue
            nfiles += 1
            lines = raw.count('\n')
            vendored = bool(VENDOR_DIR.search(rel) or VENDOR_FILE.search(rel) or (EXTRA_RE and EXTRA_RE.search(rel)))
            istest = bool(TEST_DIR.search(rel))
            if istest: has_tests = True
            for k, r in LRE.items():
                if not vendored and r.search(raw): libs[k] += 1
            s = strip_comments(raw)
            c = {k: len(r.findall(s)) for k, r in CRE.items() if k != 'hint_lockfree'}
            c['hint_lockfree'] = len(CRE['hint_lockfree'].findall(raw))
            tgt = ven if vendored else own
            tgt.update(c)
            if not vendored and not istest: ownnt.update(c)
            if vendored: loc_ven += lines
            else:
                loc_own += lines
                if istest: loc_test += lines
                ops = sum(c[k] for k in OPS); nsc = sum(c[k] for k in MOS[:5]) + c['mo_wrapper']
                if (ops or nsc) and not istest:
                    perfile.append((nsc, ops, rel))
    perfile.sort(reverse=True)
    out = {
        'repo': name, 'files': nfiles, 'loc_own': loc_own, 'loc_vendored': loc_ven, 'loc_test': loc_test,
        'build': sorted(build), 'has_test_dir': has_tests,
        'own': dict(own), 'vendored': dict(ven), 'libs': dict(libs),
        'own_nontest': dict(ownnt),
        'nt_ops': sum(ownnt[k] for k in OPS),
        'nt_sync_mo': sum(ownnt[k] for k in ['mo_acquire','mo_release','mo_acq_rel','mo_consume']),
        'nt_wrapper_mo': ownnt['mo_wrapper'],
        'nt_weak_barrier': ownnt['weak_barrier'],
        'own_ops': sum(own[k] for k in OPS), 'own_nonsc_mo': sum(own[k] for k in MOS[:5]),
        'own_files_with_atomics': len(perfile),
        'top_files': [f'{r}:{n}/{o}' for n, o, r in perfile[:8]],
    }
    print(json.dumps(out))

main()
```

## Appendix B. Per-repository extra vendored-path regexes (rule V)

```
mysql/mysql-server	(^|/)extra/
alibaba/AliSQL	(^|/)extra/
phusion/passenger	(^|/)vendor-(modified|copy)/
supercollider/supercollider	(^|/)external_libraries/
kbengine/kbengine	(^|/)kbe/src/lib/(dependencies|python)/
TrinityCore/TrinityCore	(^|/)dep/
Tencent/mars	(^|/)mars/boost/|(^|/)samples/
fluent/fluent-bit	(^|/)lib/
Tencent/puerts	(^|/)unity/native/EASTL/
weolar/miniblink49	(^|/)(v8_[0-9_]+|vc6)/
OrcaSlicer/OrcaSlicer	(^|/)deps_src/
turanszkij/WickedEngine	(^|/)WickedEngine/Jolt/
pocoproject/poco	(^|/)dependencies/
relativty/Relativty	(^|/)include/Python/
emscripten-core/emscripten	(^|/)system/lib/(mimalloc|openmp|compiler-rt|libcxx|libcxxabi|libc/musl|llvm-libc)/
wolfpld/tracy	(tracy_concurrentqueue\.h|tracy_rpmalloc|/zstd/|/libbacktrace/)
```

## Appendix C. Stage-C selection script (select.py, verbatim)

Inputs: the scan JSON, `created.tsv`, and `codes.tsv` (repo, code, note). All codes are reproduced in the CSV.

```python
#!/usr/bin/env python3
"""Apply stage B codes + stage C stratified selection; writes meta/decisions.tsv.
usage: select.py <bench_dir> [T] [per_stratum] [L_threshold]"""
import csv, sys
B = sys.argv[1]
T = int(sys.argv[2]) if len(sys.argv) > 2 else 20
K = int(sys.argv[3]) if len(sys.argv) > 3 else 10
LT = int(sys.argv[4]) if len(sys.argv) > 4 else 500000
codes = {}
for l in open(f'{B}/meta/codes.tsv'):
    r, c, n = l.rstrip('\n').split('\t', 2)
    codes[r] = (c, n)
rows = [r for r in csv.DictReader(open(f'{B}/cand.csv')) if r['S'] not in ('',) and int(r['S']) >= T]
rows.sort(key=lambda r: (-int(r['S']), -int(r['stars'])))
uncoded = [r['repo'] for r in rows if r['repo'] not in codes]
cnt = {'L': 0, 'M': 0}; res = {'L': 0, 'M': 0}; out = []
for r in rows:
    c, n = codes.get(r['repo'], ('UNCODED', ''))
    if c == 'E':
        st = 'L' if int(r['loc_own']) >= LT else 'M'
        if cnt[st] < K:
            cnt[st] += 1; d = f'SELECTED {st}{cnt[st]}'
        else:
            res[st] += 1; d = f'RESERVE {st}{res[st]}'
        out.append((r['repo'], d, '', n.split(';')[0], 'large' if st == 'L' else 'medium', n))
    elif c == 'CTRL':
        out.append((r['repo'], 'CONTROL POOL', 'CTRL', n, '', n))
    else:
        out.append((r['repo'], 'EXCLUDED', c, '', '', n))
if len(sys.argv) <= 2:
    with open(f'{B}/meta/decisions.tsv', 'w') as f:
        f.write('# repo\tdecision\tcode\tdomain\ttier\tnotes\n')
        for o in out:
            f.write('\t'.join(o) + '\n')
sel = [o for o in out if o[1].startswith('SELECTED')]
print('T', T, 'stage1', len(rows), 'eligible', sum(1 for o in out if o[1].startswith(('SELECTED', 'RESERVE'))), 'uncoded', uncoded)
for o in sel:
    print(o[1], o[0])
```
