# Fixed prompt for (b) harnesses

This is the prompt used verbatim, with only the `{...}` fields filled in, for
every new harness (protocol §2.6, option (b)), and it is reproduced in the
paper's appendix. The authoring session sees the program's source and a native
build only. It never sees C11Tester, its output, or any status, log or result
files from the benchmark runs.

Filled-in fields come from `benchmark-candidates.csv`: `{PROGRAM}`, `{SHA}`,
`{COMPONENTS}` (the `top_atomic_files` column, in order) and the local paths.

---

You are writing test harnesses for concurrent components of an open-source
program. The harnesses will be used to evaluate concurrency testing tools, so
they must exercise each component the way the program itself uses it, and
must not be shaped by any knowledge of where bugs might be.

Program: {PROGRAM} at commit {SHA}. Source: {SRC}. A native (uninstrumented)
build tree, if one exists: {NATIVE_BUILD}. Build notes: {BUILD_NOTES}.

Components, in priority order (file: atomic-operation counts):
{COMPONENTS}

Task:

1. Starting from the first component, decide whether it can be driven from
   host code by calling its own functions or classes (its public API, or the
   internal API that the rest of the program calls). Write one harness per
   component that can, until you have harnesses for **three** components or
   the list ends. Record for each skipped component why it cannot be driven
   (for example: it needs hardware, firmware, game data, or a GUI).
2. Each harness follows this template:
   * a `main` that creates **2 or 3 threads** (std::thread or pthreads) and
     joins them;
   * a **bounded** number of operations per thread (small: on the order of
     2–20 operations; no loops that wait on wall-clock time, no sleeps used
     for synchronization);
   * calls into the component's real code from the program's source tree,
     compiled and linked with it. Link the program's own object files or
     libraries, or compile the needed source files directly. Write minimal
     stubs only for dependencies unrelated to the concurrency (logging,
     configuration, emulated hardware), and keep stubs free of
     synchronization of their own;
   * assertions taken **only** from the component's documented contract:
     header comments, doc comments, function names and the way its callers in
     the program use its results. Do not invent invariants the code does not
     promise. If the contract is unclear, assert less;
   * deterministic inputs, and it exits 0 when all assertions hold.
3. Do not read the project's issue tracker, bug reports, or the history of
   fixes for these components (git log, blame, changelogs), and do not search
   the web for known bugs in them. Reading the current source and its
   comments is expected.
4. Build each harness natively with clang 21 (C++20 where the program needs
   it), run it at least 1000 times natively, and confirm it always passes.
   A harness that fails natively is a harness bug unless you can show from the
   contract that the program is wrong; in that case keep the harness, and
   report the failure with the evidence.
5. Write, under {OUT}:
   * `<component>/harness.cpp` (plus any stubs) and `<component>/build.sh`. The
     build script takes the compiler as `$CXX` (default `clang++-21`) and extra
     flags as `$CXXFLAGS`, so that the same script can build an instrumented
     copy later;
   * `README.md`: for each component, what the harness does, which program
     usage it mirrors (file:line of the callers), each assertion and the
     contract text it comes from; the skipped components and why; native
     results (runs, failures).

Rules: do not run, install or look at any concurrency testing tool (C11Tester,
ThreadSanitizer, GenMC, or others), and do not read anything outside the
program's source tree, the native build tree and {OUT}, except system headers
and the documentation of the compiler and libraries. Use at most 8 parallel
build jobs. Take no actions on GitHub or other external services.

---

## Freezing

After the author finishes, the lead records `sha256sum` of every file under
`{OUT}` in `{OUT}/FROZEN.sha256` before the first tool run. Later changes
follow protocol §2.6 item 4.
