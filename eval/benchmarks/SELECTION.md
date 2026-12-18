# Benchmark selection for the agent bug-finding evaluation

Chosen (phase 2): **catboost**, **brpc**, **rocksdb**, plus tracy (built by the
infrastructure agent as its dry run). Each has a working C11Tester build and
workload from the bring-up (status/<bench>.md), substantial in-house
concurrency code, builds per mutant in minutes, and executions of tens to
hundreds of milliseconds.

| Bench | In-house concurrency under test | Build per mutant | ms/exec | Control noise |
|---|---|---|---|---|
| catboost | lock-free MPMC queue and stack with deferred reclamation (`util/thread/lfqueue.h`, `lfstack.h`), thread pool (`pool.cpp`), future/promise state machine (`future-inl.h`), chunked SPSC/MPSC/MPMC queues (`chunk_queue/queue.h`) | 485 ninja steps, ~1 min after a 1.3 GB export | 15-40 | none in 60k+ executions |
| brpc | Chase-Lev work-stealing deque, resource/object pools with per-thread caches and global free chunks, MPSC execution queue with executor hand-off, socket wait-free write queue | ~500 steps, ~1 min | 50-300 | data-race reports in WSQ steal and bthread/bvar/vlog internals (not counted as bugs by the tool; see brpc/mutants/c0.yaml) |
| rocksdb | lock-free InlineSkipList (CAS insert, splices), WriteThread group commit (CAS-linked writer list, state machine with lazy mutex/condvar), WriteBufferManager registry, sorter and hand-off workers | ~400 steps (Debug) | 80 (skiplist, WBM) to ~700 (db_write) | see rocksdb/mutants/c0.yaml |

## Rejected or deferred

| Bench | Reason |
|---|---|
| halide | Mutants would live in the runtime (thread pool, parking lot), which is compiled to LLVM IR and embedded in libHalide; every mutant needs libHalide relinked and the generators rerun (LLVM 22 vendored). Workloads are good (empty_tasks 5 ms, lost_wakeup 46 ms) but the per-mutant build is the most fragile of the candidates. Good next candidate if a runtime-only build path is scripted. |
| pcsx2 (frozen harnesses) | Small and fast, but the mtgs control already deadlocks in ~40% of executions (F1, C11-only) and TFR has a real race in ~29% of processes; mtvu alone is clean. Too noisy as a base for mutants except mtvu. |
| katago | Search is mostly mutex-based; 0.65-0.7 s/exec and one process per execution until the stdin fix is merged. |
| fastllm | Clean and cheap (147 steps), but its thread pool is a small spin-on-atomics pool; less variety than the chosen ones. Candidate for a 5th benchmark. |
| mooncake | Clean, but 25 min build of master_client.cpp in the instrumented tree; hot-standby assertions fail from timed-wait artifacts. |
| shadps4, duckstation, lookingglass | Harness-based or partial builds with known tool artifacts; duckstation's 35+ min instrumented build. |
| v8, clickhouse, grpc, yugabyte, arangodb, qgc, hhvm | Huge builds or open tool issues (per the task brief). |

## Common conventions

* Format: the eval scripts' (HOWTO.md): `bench.yaml`, `harness/` (build.sh, build-in.sh,
  dk, run.sh, runw.py, workloads.tsv), `README.subject.md`, `README.howto.md`,
  `mutants/<mid>.{patch,yaml}`, built with `scripts/build_mutant.py` and calibrated with
  `scripts/calibrate.py` against eval/tool.lock (the first hand screening used lib-next).
* The scripts apply one patch to the pinned source, so every mutant patch is
  `base.patch` + the mutation (both against pinned), and `c00.patch` = `base.patch`
  (not empty). `base.patch` is the benchmark definition: size reductions, build glue,
  oracle strengthening, workload knobs. The mutation is the part in `scope` files.
* Builds and runs use the container (`harness/dk`, image c11bench) at fixed mount points
  (/w/src, /w/cmake, /w/out) with -ffile-prefix-map, so binaries do not name the build
  cache path (which contains the mutant id). Remaining `/w/...` strings carry no mutant id.
* `harness/run.sh <build> [workload...]` runs every workload of workloads.tsv; with a
  `--result-file` it merges the per-workload results (bugs tagged `[workload]`).
* rare-op stratum (DESIGN.md, 2026-12-18 update): mutants in an expensive or rarely
  reached operation (catboost: chunk-queue growth; brpc: execution-queue shutdown/join;
  rocksdb: write-thread leader handoff). Their yamls carry `rare_op:` (reach rate, cost,
  window recipe). catboost needed a workload knob (cq-11c, 1022 items so one chunk
  switch happens per execution), identical for all mutants and documented.
