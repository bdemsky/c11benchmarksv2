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
