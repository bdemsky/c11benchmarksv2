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
