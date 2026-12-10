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
