# Round 5 review: CDSPass (llvm21 at ae44793)

Plugin: `/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so` (identical to
`wt-fix4-pass/build/libCDSPass.so`). Runtime: `/home/bdemsky/mc/benchmarks/wt-next`.
Reproducers and the helper are in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review5-pass/`
(called `$S` below).

`$S/run.sh FILE OPT "C11TESTER options" [cflags]` compiles FILE (`.c` with clang-21 and
`-I<runtime>/include`, `.cc` with clang++-21 -std=c++20) at `-OPT -g -fpass-plugin=<plugin>`,
links `-L<runtime> -lmodel -lpthread`, prints the number of `cds_spin_enter`/`cds_zne_*`
calls in the instrumented IR ("marks"), and runs it under `ulimit -v 8000000` and
`timeout -s KILL 120`, keeping the summary lines. Pass options are given as
`-Xclang -load -Xclang <plugin> -mllvm <opt>` (`$P` = the plugin).

## Result: 1 major, 1 minor

## Major

### 1. CAS retry loop (default, non-strict rule): a bug is missed when the value first loaded for the CAS is also used elsewhere

- Location: `CDSPass.cpp:1204-1215` (`phiRelated`, `REL_CASCMP` accepts the old value of
  the loop's own CAS when not `Strict`), `:1833` `carriesLoad` (it does not follow an
  `extractvalue` of a `cmpxchg`, so such a phi is not "carried" and `carriedPhis` does not
  check it), `:1942` (marked with report = 0).
- Relation to known items: this is the rule behind the documented spin-cas5 difference.
  The README and the `ClStrictCasRetry` comment describe its effect as lost complete
  executions, that is, a count difference. The program below shows that it can also miss
  an assertion. No unusual shape is needed: a plain CAS-loop update that also keeps the
  value it first loaded.
- Scenario: `seen = x.load(); cur = seen; while (!x.compare_exchange_weak(cur, cur + 1));
  if (cur != seen) contended++;`. The header phi `cur` takes the initial load and the
  failed CAS's old value. The loop is marked, so an iteration whose CAS fails blocks on the
  backedge. Every execution where the first CAS fails is dropped. GenMC's argument is that
  the same run with the initial load reading the newer value is explored anyway. That
  equivalent run has `seen == cur`, so a use of `seen` outside the phi (here, the
  contention check) can never observe the difference. The same happens when an effect
  separates the initial load from the loop: in `$S/casr2.c[c]` a `ready` store between
  them gives the other thread's write no way to come before the load.
- Reproducers: `$S/casr3.c` (C), `$S/casr3.cc` (C++ std::atomic with lambdas); also
  `$S/casr2.c`, `$S/casr2.cc` (an effect between the load and the loop).
- Commands and output (identical at -O1 and -O2, in both C and C++):
  - `$S/run.sh $S/casr3.c O1 "-g"`: marks 1 (`call void @cds_spin_enter(i32 0, ...)`);
    `TruSt: complete executions: 2`, `blocked executions: 2`, `buggy executions: 0`,
    `Number of buggy executions: 0`.
  - `$S/run.sh $S/casr3.cc O2 "-g"`: marks 2; complete 2, blocked 2, buggy 0.
  - Expected: the assertion fails (both threads read 0, then one CAS fails).
    - Random mode on the same binary:
      `C11TESTER=-x100 $S/casr3.c.O1.exe` gives `Number of buggy executions: 48`
      (`__assert_fail`).
    - `-O0` (loop not marked): `[BUG] Abort`, buggy 1.
    - `-Xclang -load -Xclang $P -mllvm -cds-strict-cas-retry` at -O1: marks 0,
      `[BUG] Abort`, buggy 1.
  - casr2: `$S/run.sh $S/casr2.cc O1 "-g"` gives complete 1, blocked 2, buggy 0.
    `-cds-strict-cas-retry` gives `[BUG] Abort`. `-x100` gives 22 buggy.
- GenMC (`genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr --disable-ipr
  --disable-bam --disable-helper -- $S/casr3.c`): "No errors were detected", 2 complete,
  2 blocked. GenMC has the same hole, so this keeps GenMC parity, but the verdict is wrong.
- Fix direction: keep the non-strict CAS-retry marking (mpmc-queue, linuxrwlocks, etc.)
  only when GenMC's equivalence argument holds:
  - every preheader incoming value of the phi is a load whose only use is the phi;
  - nothing with an effect (write, fence, call) lies between that load and the loop entry.

  Otherwise treat the loop as strict, or leave it unmarked.

## Minor

### 2. A spin loop that reads a volatile access the pass leaves native (16-byte or non-scalar) is still marked: false deadlock

- Location: `CDSPass.cpp:1742` `atomicLeftNative`. Since ad6d75d it counts volatile accesses
  as left native only for non-zero address spaces. `instrumentVolatile` (`:849`, `:861`)
  also leaves native, with no instrumentation at all, the volatile loads and stores whose
  size is not 1/2/4/8 bytes or whose type is not int/ptr/FP (`volatile __int128`,
  `long double`, vectors). The model never sees these, and round 4 (#3) set the rule that
  a loop containing such an access must not be marked.
- Reproducer: `$S/vw2.c`. A main-thread loop
  `while (!atomic_load(&stop)) if (status != 0) break;` polls `volatile __int128 status`,
  and another thread sets `status = 1`. The program terminates natively.
- Commands and output:
  - `$S/run.sh $S/vw2.c O1 "-g"`: marks 1;
    `[BUG] Deadlock detected (every thread is blocked, and each blocked thread's reads
    already see the latest writes)`, `Number of buggy executions: 1`.
  - With `-Xclang -load -Xclang $P -mllvm -cds-spin-assume=false`: marks 0;
    `executions cut off by the event bound: 1 (INCOMPLETE)`, with no bug reported. A
    simpler poll, `$S/vw.c` (`while (v == 0);`), gives "complete 0, blocked 1" with no
    warning when marked.
  - Native: `clang-21 -O1 vw2.c -lpthread` exits 0.
- Why minor: 16-byte shared data is outside what the model handles (16-byte atomics are
  left native too), and the program cannot be checked either way. But marking turns an
  honest INCOMPLETE into a false deadlock.
- Fix direction: in `atomicLeftNative`, also return true for a volatile load or store whose
  size is not 1/2/4/8 bytes or whose type fails `isIntOrPtrOrFP`, matching
  `instrumentVolatile`.

## Checked, no problem found

All runs below use `-g`, at -O1 and -O2 unless stated, with a correct version and a planted
bug. In every case the bug was found and the correct version gave no bug and no false
deadlock.

- Message passing with a relaxed flag (`$S/t1.cc`): race found at -O1 and -O2. At -O0
  std::atomic calls are not inlined, so the loop stays unmarked (known; INCOMPLETE).
- Test-and-test-and-set spinlock (`$S/t2.cc`).
- Seqlock reader loop (`$S/seq.cc`; bug: seq bumped after the data writes): the assertion
  was found. A reader with `atomic_thread_fence` is left unmarked (fences are not
  harmless), a missed reduction only.
- Sense-reversing barrier with fetch_sub and spin (`$S/bar.cc`).
- Ticket lock with 3 threads (`$S/tick.cc`; bug: relaxed unlock).
- Peterson's lock in a loop (`$S/pet.cc`; bug: release/acquire instead of seq_cst):
  mutual-exclusion race found.
- Reader-writer lock with FAI-ZNE reader retry, an inner spin and a CAS writer
  (`$S/rw.cc`, 8 marks).
- Spin loop left by a C++ exception (`$S/exc.cc`): the catch and the assertion work
  through EscapeEnumerator's cleanups.
- `std::mutex` / `lock_guard` polling loop (`$S/lz.cc`): not marked (a header phi carries
  the result), so no lock-ZNE false deadlock.
- Plain-flag spin at -O0 (`$S/pl.c`): marked, race reported.
- No load speculation under the plugin (`$S/spec.c`, `$S/lv.c`):
  - SROA/InstCombine select-of-pointers keeps the branch;
  - the loop vectorizer does not form gapped stride-2 wide loads, which would read
    elements the source does not.
- Code reading (correct, nothing to report):
  - read-before-write elision in `chooseInstructionsToInstrument`: flushed at acquire
    atomics and calls;
  - `invertConstEntryLoop` dominance after redirecting the preheader;
  - header-test cloning operand remapping;
  - `localStoreHarmless` with nested loops;
  - the `spinExitLoad` preconditions.

## Triage (coordinator, 2026-12-10)
- 1 MAJOR, confirmed: casr3.c at -O1 -g gives buggy 0 (complete 2, blocked 2); at -O0 buggy 1. Realistic
  contention-counting pattern. Dispatched to fix5-pass.
- 2 minor, cheap: dispatched with 1.
