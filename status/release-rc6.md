# C11Tester RC6 release assessment

December 16, 2026 · Linux x86-64 · Clang 21 · C++20

**Recommendation — retain release-candidate status.** Ordinary randomized execution and the Python and MCP interfaces have a tested distribution. Keep guided exploration opt-in. All 20 application projects contributed runnable tests. In the primary sweep, 397 of 449 selected commands reached their checker budget at least once. This is a bounded compatibility study. Full-engine V8, the full HHVM workload, and some large executions remain unverified. The repository’s independent review before merging is outstanding.

## What changed during validation

* GoogleTest failures in RocksDB and ClickHouse exposed loss of the status returned by main. The runtime now preserves the last nonzero program status across executions and reports `program_exit` independently of checker findings. On this build all 38 completed commands with assertion failures had nonzero program status.
* Ordinary randomized execution can report data races while `buggy` stays zero. The result file, Python and MCP now include `race_executions`, `first_race_execution` and `external_write_executions`. These count recorded executions, including potentially partial paths. The first race is one-based, with zero for none. Watch for diagnostic output on interrupted executions that never reached the next checkpoint.
* A reaped helper could briefly have a zero parent PID in Linux procfs. Its signal could stop the checker. Applying the existing missing-sender rule passed 500 consecutive reproductions. A zero session startup timeout now expires before launching a process.
* The archive includes the runtime and pass sources, a separate debug file, internal checksums, tests, and a quickstart. The rebuilt runtime and pass matched the distributed binaries byte for byte. The final source-only changes made the default Make target tolerate the absent Markdown converter and isolated regression watchdog output.

## Ordinary randomized execution

We used the repository’s application builds, native counterparts, and lib-next baseline. The release runtime was mounted read-only over legacy RPATH references inside the container. Runtime and pass hashes and checkout revisions are in `provenance.json`. Existing instrumented applications exercise runtime compatibility. The six frozen emulator harnesses were rebuilt with checksum-verified sources. The supplemental application tests and the annotated translation units also exercise the packaged pass. Linked dependencies can retain older instrumentation.

An invocation is one process, potentially containing many executions. A filter is one configured command, which can name multiple tests or overlap another filter. The baseline summary comes from text. Candidate counts come from the checker result file. Budget completion requires the requested execution count and a complete checker result without truncation, empty selection or known startup failure. Reports, test failures and nonzero returns remain visible in the completed set. A completed count never certifies correctness.

* 449 native commands, including 414 without a detected launch, selection, assertion or exit problem. Two native commands had assertion failures, two others exited unsuccessfully, one timed out, one selected no tests and 29 failed during startup.
* 2,186 of 2,239 candidate invocations met budget, totaling 22,421 executions. The other 53 invocations included 4 timeouts, 19 memory failures, one empty test filter and 29 engine startup failures.
* Within budget-complete runs the checker counted 1,691 buggy executions, 3,779 executions reporting a race and 329 with external writes. These categories can overlap. They count occurrences, not distinct defects. 40 invocations recorded a nonzero application status.
* Seeds 101–103, with early stops on missing, empty, timed out or short runs. The 29 engine launch failures were checked once per candidate filter. The six frozen harnesses used 1,000 executions per seed, except ThreadedFileReader which used 1,000 separate processes in total because the test removes its image. Other budgets were 1–100 per invocation. Per-run budgets, statuses and elapsed times appear in `runs.csv`.

### Application results

Met and attempted are invocation counts. Execution and diagnostic columns include only invocations meeting budget. The timing column comes from a separate paired sample.

| Project | Filters | Native OK | Met / attempted | Executions | Buggy | With races | With external writes | Time ratio |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| arangodb | 32 | 32 | 60 / 72 | 60 | 0 | 18 | 6 | 1.047 |
| blink | 1 | 1 | 3 / 3 | 30 | 0 | 30 | 30 | 1.015 |
| brpc | 14 | 13 | 42 / 42 | 690 | 0 | 94 | 30 | 1.041 |
| catboost | 18 | 18 | 54 / 54 | 540 | 0 | 0 | 0 | 0.957 |
| clickhouse | 10 | 9 | 30 / 30 | 456 | 0 | 0 | 0 | 0.989 |
| duckstation | 10 | 10 | 30 / 30 | 600 | 0 | 0 | 0 | 0.995 |
| fastllm | 2 | 2 | 6 / 6 | 30 | 0 | 0 | 0 | 1.027 |
| grpc | 20 | 20 | 60 / 60 | 153 | 0 | 0 | 0 | 1.063 |
| halide | 11 | 11 | 24 / 27 | 51 | 0 | 0 | 6 | 1.012 |
| hhvm | 1 | 1 | 3 / 3 | 300 | 0 | 300 | 0 | 1.011 |
| katago | 2 | 2 | 6 / 6 | 6 | 0 | 0 | 0 | 0.983 |
| lookingglass | 2 | 2 | 6 / 6 | 600 | 0 | 0 | 0 | 1.114 |
| mooncake | 83 | 82 | 246 / 247 | 738 | 0 | 0 | 63 | 1.003 |
| pcsx2 | 3 | 3 | 1006 / 1006 | 7000 | 1200 | 296 | 0 | 1.006 |
| qgc | 8 | 6 | 15 / 18 | 15 | 0 | 3 | 15 | 1.023 |
| rocksdb | 129 | 129 | 387 / 387 | 1869 | 0 | 29 | 1 | 1.028 |
| shadps4 | 3 | 3 | 9 / 9 | 9000 | 491 | 3000 | 0 | 0.978 |
| tracy | 5 | 5 | 15 / 15 | 45 | 0 | 6 | 0 | 1.056 |
| v8 | 31 | 2 | 6 / 35 | 60 | 0 | 0 | 0 | 1.121 |
| yugabyte | 64 | 63 | 178 / 183 | 178 | 0 | 3 | 178 | 1.000 |

### Runtime comparison

The median across the 20 project medians was **1.013×** candidate time divided by baseline time. Each project used one short workload chosen from the initial sweep, four new seeds (201–204), up to 25 executions, and alternating arm order. All 80 pairs met budget. A ratio above one means the candidate took longer. See `paired.csv` and `reproduce/sample.json`. Other work ran concurrently. Small differences can be noise. The broad sweep ran under different load across arms and is unsuitable for a speed claim.

## Guided versus random

The final comparison covers 39,000 executions. All 26,000 observed and guided executions passed the checker’s coverage validation. The 13,000 plain random executions carry no projection overhead. No comparison arm reported an execution in the checker’s buggy category. Race counts are reported separately.

For each test we ran the same annotated binary with ordinary random choices, passive observation of random choices, and active guidance. The order rotated across ten seeds, each with 100 executions per arm. Each row sums counts across seeds and explorers. A witness is a target matched in a validated execution. Reoccurrence in another seed contributes again. The target universe depends on observations and the selected groups. No row measures the fraction of all possible executions explored.

Coverage divides guided witnesses by observed random witnesses. Cost divides guided time by plain random time. Rate divides coverage by cost, estimating relative witnesses per second using the plain random cost. The estimate excludes passive observation overhead. Wins count seeds where guidance witnessed more targets. Cap zero uses the default growing worklist, still constrained by memory. Row totals can include targets from incomplete projections. Consult `guided.csv` for discarded proposals, bounded histories and other limits.

| Test | Cap | Random witnesses | Guided witnesses | Wins / 10 | Coverage | Cost | Rate | Racy random / guided |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| RocksDB insert 1 | 0 | 2064 | 5742 | 10 | 2.782 | 1.146 | 2.428 | 0 / 0 |
| RocksDB insert 2 | 0 | 1927 | 4443 | 10 | 2.306 | 1.106 | 2.084 | 0 / 0 |
| RocksDB insert 3 | 0 | 2015 | 5171 | 10 | 2.566 | 1.14 | 2.252 | 0 / 0 |
| RocksDB insert with hint 1 | 0 | 2031 | 5784 | 10 | 2.848 | 1.178 | 2.419 | 0 / 0 |
| RocksDB insert with hint 2 | 0 | 1935 | 4444 | 10 | 2.297 | 1.118 | 2.055 | 0 / 0 |
| RocksDB insert with hint 3 | 0 | 2016 | 5204 | 10 | 2.581 | 1.136 | 2.272 | 0 / 0 |
| HHVM | 0 | 12793 | 12339 | 3 | 0.965 | 8.875 | 0.109 | 997 / 890 |
| HHVM | 1024 | 2621 | 2351 | 3 | 0.897 | 2.531 | 0.354 | 997 / 837 |
| CatBoost multiple consumers | 0 | 33808 | 34308 | 7 | 1.015 | 10.017 | 0.101 | 0 / 0 |
| CatBoost multiple consumers | 1024 | 5062 | 5506 | 8 | 1.088 | 1.739 | 0.626 | 0 / 0 |
| CatBoost single consumer | 0 | 2455 | 3204 | 10 | 1.305 | 1.299 | 1.005 | 0 / 0 |
| V8 | 1024 | 1131 | 1750 | 7 | 1.547 | 7.967 | 0.194 | 0 / 0 |
| brpc work stealing | 0 | 1906 | 2295 | 8 | 1.204 | 1.32 | 0.912 | 23 / 8 |

Across the six RocksDB variants guidance won 60 of 60 seed comparisons, with **2.57×** the witness count and **2.26×** the estimated rate. CatBoost’s multiple consumers and HHVM illustrate the cost of large worklists. A cap of 1,024 changes what can be discovered and sacrifices absolute coverage. In brpc and HHVM race reports were less frequent under guidance. A larger witness count does not imply a higher defect yield. Retain ordinary random runs in a testing campaign.

RocksDB uses skip-list link loads and CAS operations. CatBoost uses queue-root accesses during enqueue and dequeue-all. The HHVM test tracks insert, iterator advance, and begin. The brpc work-stealing pilot tracks steal, pop and push. V8 tracks byte-increment operations, including triples. The prior unrestricted V8 exploratory comparison timed out in seed 101 after 41 directed executions in 60 seconds. Only the capped configuration is included in the final table. No timeout was converted to zero coverage.

## Standalone C++20 model checking

Each rebuilt frozen harness used `-g -M cpp20 --time-limit=120` and a 150-second outer timeout. Stopping at the first bug or a time budget prevents an exhaustiveness claim. None of the six runs established absence of bugs.

| Harness | Executions | Complete | Blocked | Pruned | Stop |
|---|---:|---:|---:|---:|---|
| pcsx2 / mtgs | 2 | 1 | 0 | 0 | Deadlock report |
| pcsx2 / mtvu | 2247 | 1870 | 377 | 2005 | Time limit |
| pcsx2 / threadedfilereader | 2 | 1 | 0 | 0 | Image reopen assertion after unlink |
| shadps4 / audioout | 6004 | 4283 | 1721 | 2192 | Time limit |
| shadps4 / font | 1 | 0 | 0 | 0 | Data race report |
| shadps4 / pthread | 81 | 40 | 40 | 69 | Deadlock report |

The shadPS4 audio test emitted mixed-size restart warnings. It is outside the supported fixed-width semantics and contributes no memory-model validation. The ThreadedFileReader abort is consistent with the harness unlinking its file before the second execution. Treat this as a harness limitation. The ordinary sweep used fresh processes to avoid that issue.

## Release limits

* **V8.** The full engine’s Oilpan reservation failed for 29 filters, including native controls, under the handoff’s 8,000,000 KiB virtual address ceiling. We linked two existing atomic tests against the V8 base library and GoogleTest without starting the engine. These tests do not cover the engine workloads. The capped byte-increment comparison dropped over 109 million proposals in directed runs. Counts refer to proposals and can include repeated opportunities. The measured coverage is heavily bounded.
* **HHVM.** The pinned runtime cannot be built with the current dependency set. A reduced version of the existing ConcurrentSList stress test used three threads, four items each and batches of two. The standalone build replaced the Folly pause and GoogleTest wrappers with the x86 pause intrinsic and GoogleTest directly. It did not exercise APC, slab allocation, or JIT translation.
* **Mooncake.** The storage backend’s io_uring filter selected no tests in the available build. No test success is inferred.
* **Resources.** ArangoDB had 12 memory failures, YugabyteDB five and Halide two. Three QGroundControl tests reached 90 seconds and Halide’s largest lost-wakeup case reached 125 seconds. Separate retries under lower load completed the QGroundControl pipeline shard in about 59 seconds. The recording and sink cases timed out again. Halide exhausted its snapshot heap. The main table retains the first results.
* **Interpretation.** The 38 completed assertion-failing invocations were in RocksDB and ClickHouse. Two Tracy capture invocations returned 2. Reports are observations to investigate. Application failures, environment failures, incomplete instrumentation and checker limitations are all possible. Randomized execution uses the fixed SC order and requires acyclic program order plus reads-from. Wider or overlapping mixed-width atomic objects are outside this release’s supported model.
* **Distribution.** The public archive is a candidate for local evaluation. The benchmark repository’s independent review and release decision are outstanding. No merge, remote publication, or replacement of the shared baseline was performed.

## Verification and evidence

The final runtime passed 2,054 regression checks across 572 files, including 21 signal checks run in the foreground. The nested-fork comparison passed 58 of 58. The guided integration, Python session workflow, MCP client, API review suite, and archive quickstart passed. Earlier background invocations inherited ignored SIGINT, so their signal results were invalid. The foreground runner now prevents the watchdog sleep from holding the captured output pipe open. The final packaged runner passed the signal suite together with helper reaping and trace churn, 29 checks in all. Those checks overlap the main suite.

The evidence bundle includes per-run CSVs, compact verification output, guided JSON records, the source revisions and the reproduction scripts. Small timing samples, nonuniform execution budgets and separate trials on a shared machine limit generalization. This campaign does not estimate the rate of confirmed new defects.

The archive SHA-256 is `476940afbdddf8034866fc45e7c3164178b1fba0124f68def9ad25bf513fd824`.

The [campaign instructions](../scripts/release-campaign/README.md), [per-run results](release-rc6/runs.csv), [guided measurements](release-rc6/comparison.csv), and [verification summary](release-rc6/verification.txt) are in this repository.
