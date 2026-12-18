# Brief: bring up a benchmark program under C11Tester randomized mode

Goal: for each assigned program, (1) build it with C11Tester instrumentation,
(2) run a protocol-conformant workload under C11Tester's randomized
exploration (randomized mode, *not* -g), and (3) record what happened.  This is
infrastructure bring-up for a paper; honesty about failures matters more than
getting everything green.

## Environment
* Read /home/bdemsky/mc/benchmarks/README.md first; the selection protocol is
  /home/bdemsky/mc/c11tester/doc/benchmark-selection.md (§2.6 harness rules,
  §3.2–3.3 per-program notes: pinned SHA, top atomic files, harness ideas)
  and doc/benchmark-candidates.csv (column top_atomic_files etc.).
* Build and run inside the container: prefix commands with
  /home/bdemsky/mc/benchmarks/bin/dk (Ubuntu 26.04 + clang-21 + most
  dev packages, /home/bdemsky/mc mounted at the same path, runs as you).
  If a package is missing, note it in your status file and work around it
  (vendored copy, disable the feature) rather than editing the Dockerfile;
  if it is truly blocking, say exactly which apt package is needed.
* Compilers: CC=/home/bdemsky/mc/benchmarks/bin/cc CXX=/home/bdemsky/mc/benchmarks/bin/c++
  (clang-21 + CDSPass + libmodel). For CMake pass -DCMAKE_C_COMPILER/-DCMAKE_CXX_COMPILER.
  C11TESTER_PLAIN_SKIP=<regex on source path> skips race instrumentation of
  plain accesses for compute-heavy code that is not shared across threads
  (atomics stay instrumented). C11TESTER_NATIVE=<regex> removes all
  instrumentation from matching files (only for code without atomics/sync
  that the workload runs on other threads; uninstrumented spinning on
  atomics will hang the model). Record every use.
* Also make a native build (plain clang-21) for a baseline timing.
* Use at most 8 parallel compile jobs (-j8); other agents share the machine.
* Clone into /home/bdemsky/mc/benchmarks/src/<short-name> and check out the
  pinned SHA from the selection doc. Shallow fetch is fine (git init; git
  fetch --depth 1 origin <sha>), or full clone if the build needs history.

## Running C11Tester (randomized mode)
* Env var C11TESTER="-x<N>" sets the number of executions; "-v1" prints the
  program's stdout per execution (C11Tester captures it; without -v you see
  nothing from the program). "-h" lists options. Do not use -g.
* The model starts at the first pthread_create; the fork-based snapshot is
  taken there and every execution restarts from it.
* Known: everything after the first thread is instrumented and ~30x slower;
  keep workloads small (few threads, few iterations). Wrap every run in
  `timeout`. Programs that read stdin get it only in the first execution.
* Debugging: gdb works under dk (ptrace allowed in the container). Use
  `set follow-fork-mode child`. Never use `pkill -f` with a pattern that can
  match your own shell; kill by PID.

## Workload rules (from the protocol, §2.6)
* Targets: components owning the atomics in the program's top-3 atomic files.
* Preference: (a) an existing multi-threaded unit/stress test exercising the
  component, unmodified except smaller sizes (threads/iterations); (c) the
  project's own test binary or a canned whole-program workload.
* Do NOT write new harnesses (option b): the protocol requires those to be
  written by a separate session without tool output. If only (b) would work,
  say so and describe what the harness would need.
* Do not go looking for bugs, change assertions, or read tier-G fix commits.
  Record findings (data races, assertion failures, crashes, deadlocks that do
  not happen natively) exactly as reported, with the command to reproduce.

## Hard rules
* Do not modify /home/bdemsky/mc/c11tester, /home/bdemsky/mc/c11tester-llvm,
  /home/bdemsky/mc/ref, or the files in /home/bdemsky/mc/benchmarks/bin and
  docker/. Never rebuild libmodel or the plugin. If C11Tester itself is the
  blocker (missing interception, crash inside libmodel, hang in the model),
  reduce it to the smallest reproduction you can and report it; the lead
  will fix the tool.
* No network actions besides fetching sources/deps (no GitHub issues,
  comments, forks, stars).
* Write your results to /home/bdemsky/mc/benchmarks/status/<short-name>.md:
  pinned SHA, build commands (exact, reproducible), instrumentation
  exceptions (PLAIN_SKIP/NATIVE and why), workload chosen and why (which
  protocol option, which component), native vs instrumented time per run,
  executions run, findings, tool problems (with repro), and what remains.
  Keep build/run scripts in /home/bdemsky/mc/benchmarks/scripts/<short-name>/.

Known tool fixes already in: pthread_cond_clockwait/mutex_clocklock
interception. Known gap: user stdout is lost unless -v.
