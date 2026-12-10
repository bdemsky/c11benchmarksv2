# Round 4 review: CDSPass (pass tree at ccb4654, diff 8694d0d..ccb4654)

Trees: pass `/home/bdemsky/mc/benchmarks/wt-review4-llvm` (plugin
`build/libCDSPass.so`), runtime `/home/bdemsky/mc/benchmarks/wt-review4`.
Reproducers and the helper script are in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review4/pass/`
(called `$S` below).

`$S/run.sh FILE OPT "C11TESTER options" [cflags]` compiles with
`clang-21 -OPT -g -fpass-plugin=<plugin> -I<runtime>/include FILE -L<runtime> -lmodel -lpthread`,
prints the number of `cds_spin_enter`/`cds_zne_*` calls in the instrumented IR
("marks"), and runs under `ulimit -v 8000000` and `timeout -s KILL 120`.

## Major

### 1. A local stored in a spin loop and read after it is treated as harmless (-O0): lost executions, missed assertion

- Location: `CDSPass.cpp:1426` `localStoreHarmless`, the load collection at
  line 1445 (`if (L->contains(LD))`).
- Scenario: the rule only looks at loads of the local inside the loop. A
  local that an iteration stores and that is read after the loop carries the
  value out of an iteration that the backedge then blocks. In
  `for (;;) { if (load(x)) break; tmp = load(y); } assert(tmp != 1);`
  the iteration that reads `y == 1` blocks on the backedge, and the exit
  iteration does not read `y`, so `tmp == 1` after the loop is never explored.
- Reproducer: `$S/f1.c`
- Command: `$S/run.sh $S/f1.c O0 "-g"`
- Observed: marks 1; `TruSt: complete executions: 1`, `blocked executions: 2`,
  `buggy executions: 0`.
- Expected: the assertion fails. Random mode on the same binary hits it:
  `C11TESTER=-x200 $S/f1.c.O0.exe` prints `__assert_fail` repeatedly.
- -O0 vs -O1: at -O1 `tmp` is a header phi carrying a load, the loop is left
  unmarked (marks 0), and `-g` needs a bound. So the same source is marked
  at -O0 only.
- GenMC (`genmc -rc11 -disable-mm-detector --disable-estimation f1.c`) does
  not reduce this loop: it prints "The execution graph seems quite large" and
  runs into the 120 s limit, so this marking goes beyond GenMC and is unsound.
- Fix direction: also reject the store when the alloca has any load outside
  the loop that the store can reach (simplest: any load outside `L`).

### 2. carriedPhis ignores uses of a carried phi after the loop when the loop has another exit: lost executions, missed assertion

- Location: `CDSPass.cpp:1861` `carriedPhis`, line 1876
  (`if (L->contains(I) && ...)`): only in-loop uses of the phi are checked.
- Scenario: the header's cloneable test is the only in-loop use of the
  carried phi, so the loop is marked (carried == 1) and the backedge blocks
  when the cloned test stays in the loop. But a second exit in the body
  leaves in the *next* iteration with the carried value, which is used after
  the loop:
  `r = load(x); while (r != 5) { if (load(z)) break; r = load(x); } assert(r != 4);`
  The iteration that reads `x == 4` blocks; the execution "read 4, then see
  `z == 1` and break with r == 4" is lost.
- Reproducer: `$S/f2.c` (the writer stores x = 4 only after the reader's
  first read, so r == 4 can only come from a loop iteration).
- Command: `$S/run.sh $S/f2.c O1 "-g -b 80"`
- Observed: marks 1; `complete executions: 2`, `blocked executions: 3`,
  `buggy executions: 0`.
- Expected: the assertion fails. Random mode on the same binary hits it:
  `C11TESTER=-x200 $S/f2.c.O1.exe` prints `__assert_fail` repeatedly.
- GenMC has the same hole (2 complete, 3 blocked, "No errors were detected"),
  so the counts agree with GenMC; but the README says the pass is stricter
  than GenMC exactly for loop-carried values, and this shape is not covered.
- Fix direction: return 2 when a carried phi (or a cone value) has a use
  outside the loop and the loop has an exiting block other than the header.

## Minor

### 3. A loop whose only read is a volatile load through a non-zero address space is marked as a spin loop

- Location: `CDSPass.cpp:1742` `atomicLeftNative` (only `I.isAtomic()`
  accesses count as left native) with `isSpinLoop` line 1494 (any `LoadInst`
  sets `hasLoad`).
- Scenario: commit 5d1cbcc leaves volatile accesses through `__seg_fs` /
  `__seg_gs` native, and its stated rule is that a loop containing an access
  the model never sees must not be marked. That is applied to atomics only.
  A volatile segment load (a model action in address space 0) is now
  invisible to the runtime, yet the loop is marked with report = 1.
- Reproducers: `$S/as.ll` (`@vol`, `@mix`), `$S/f4.c`.
- Commands:
  `opt-21 -load-pass-plugin=<plugin> -passes=cds $S/as.ll -S -o -` (`@vol`
  and `@mix` get `cds_spin_enter`);
  `$S/run.sh $S/f4.c O1 "-g -b 100"`.
- Observed for f4.c: marks 2; `complete executions: 0`, `blocked executions: 2`,
  no INCOMPLETE warning, although the program terminates natively
  (`clang-21 -O1 f4.c -lpthread`, exit 0).
- Expected: loop left unmarked. With `-mllvm -cds-spin-assume=false` the run
  also finds no complete execution (the native read does not see the model's
  store), but it says so: `executions cut off by the event bound: 1 (INCOMPLETE)`.
  The effect of the marking is therefore a silent "all blocked" result instead
  of an honest INCOMPLETE; no false deadlock was observed.

## Suspicions (not confirmed)

- Finding 1's root cause also applies to `faiZNE` and `lockZNE`, which now
  call `harmless(I, L, &DT)`: a local stored before the decrement/unlock and
  read after the loop. Not reproduced: my one attempt (`$S/f3.c`) was matched
  as a spin loop, not as FAI ZNE, and its RMWs count as writes, so the
  assertion was found.
- Finding 2's shape with the carried value kept in a local at -O0 was not
  tried.

## Checked, no problem found

- `memcpy.inline` / `memset.inline` with run-time length (`$S/mi.ll`): two
  intrinsics in one block, i32 and i128 lengths, a landing-pad block, a
  single-block loop, a phi user after the block. IR verifies at O0 and O1
  pipelines; chunk and tail loops cover the right offsets.
- Invoke latches (`$S/eh.ll`): `invoke @__VERIFIER_assume` with the header as
  normal destination, with and without a landing pad in the loop, and with a
  carried header phi whose test is cloned onto the split edge. No crash,
  valid IR. The two shipped .ll tests still pass through `-passes=cds`.
- Non-zero address spaces (`$S/as.ll`): mixed-space memcpy, memcpy.inline and
  volatile memset are left alone; a volatile segment store keeps the loop
  unmarked.
- A flag set by control flow that depends on a load (`$S/cf.ll`): not marked
  (`headerPhisOK` rejects the constant incoming value).
- Pure-intrinsic rule: read through the attribute sets of the likely
  candidates (rdtsc, rdrand, stacksave, lfence, coro.suspend are not
  `memory(none)`); nothing with a visible effect found. Not tested.
