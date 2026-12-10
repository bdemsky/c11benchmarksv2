# Gate review 6: CDSPass fix6-pass (e86dc85, d144d19, 22e1e24)

Plugin: `/home/bdemsky/mc/benchmarks/wt-fix6-pass/build/libCDSPass.so`. Runtime: `/home/bdemsky/mc/benchmarks/wt-next`.
Scratch and reproducers: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate6pass/`
(`$S` below). `$S/run.sh FILE OPT "opts" [cflags]` compiles FILE with the plugin, then runs it under
`ulimit -v 8000000` and `timeout -s KILL ${TMO:-120}`.

## Result: no significant problems

All 6 new regression tests pass (`CDSPASS=<plugin> test/regress/run.sh ...`: 10 passed, 0 failed).

## 1. FP / unsupported atomicrmw expansion (e86dc85): equivalent in both modes

- **-g counts match the integer program.** `$S/cnt_{double,long}.cc` is 4 RMWs in 3 threads
  (fetch_add, fetch_add, fetch_add, fetch_sub), then `assert(s == 0)`. Both give 12 complete
  executions and 0 buggy, at -O0 and -O2. The double version also has 67 blocked executions: these
  are failed-CAS iterations, which the marking discards.
- **Synchronization is kept.** Each program was also written with an integer fetch_add, and the two
  versions gave the same counts:
  - `$S/relseq_*.cc`: a release RMW, then a relaxed RMW that continues the release sequence, read by
    an acquire load and by an acq_rel RMW. Both versions: 24 complete, 0 buggy.
  - `$S/sb_*.cc`: store buffering, where each thread does a store and then a seq_cst RMW. Both: 3
    complete, 0 buggy.
  - `$S/rlx_*.cc`: the relaxed-RMW publish bug. Both report the race. `-x200` agrees.
- **NaN, -0.0, fmax and fmin are handled.** `$S/nan.cc`:
  - `x = NaN` with fetch_add and fetch_sub from two threads terminates. The CAS compares bits, and
    the result stays NaN.
  - `-0.0 + 0.0` and `+0.0 + -0.0` give +0.0, as in the native build.
  - `__atomic_fetch_max` / `__atomic_fetch_min` on a float (`atomicrmw fmax/fmin`, including a NaN
    operand) also work.
  - Result: 0 buggy at -O0 and -O2.
- **Extra executions, not a verdict problem.** When an RMW leaves the bits unchanged (NaN+1, or
  fmin with NaN), the relaxed guess can read an older store with the same bits, and the CAS still
  succeeds. That adds equivalent executions: `$S/one_x.cc` gives 4 complete where the integer
  analogue would give 2. Relatedly, the fmax of -0.0 and +0.0 may return either zero, so -O0 and -O2
  differ (4 complete vs 3). LLVM's maxnum semantics allow either.

## 2. Masked lanes (d144d19): no miscompile found

`$S/mk.ll` is hand-written IR, driven by `$S/drv.c` (2 threads). It covers:
- masked.load and masked.store of `<8 x i32>` and `<16 x i8>`, masked.store of `<2 x i128>` and
  `<3 x i32>`;
- gather and scatter of `<4 x i64>` through a `<4 x ptr>` with stride 3;
- expandload and compressstore of `<8 x i32>`;
- a mask of 0, and a constant all-false mask.

For every case (22 runs), the race is reported only when the other thread writes the element of an
active lane, including element 1 for compressstore and expandload (the packed position). Results under
the model match the native build bit for bit.

## 3. Elision (22e1e24): nothing missed or added

The width check uses the store size, and a scalable type gives 0, so the load is not elided. A masked
store is not a StoreInst, so it cannot elide a load. Nothing else changed.

## Observation (pre-existing, not caused by this branch)

Under -g, a spin loop whose body contains a CAS-retry loop does not finish within 120 s.
- `$S/spin2_double.cc`: `while (x.fetch_add(0.0, acquire) != 1.0);`
- The integer `fetch_add(0)` version finishes with 2 executions.
- The same hang already happens before this branch:
  - in C, with clang's own loop (`$S/spin_c.c`, `while ((x += 0.0) != 1.0);` on `_Atomic double`);
  - with a hand-written integer CAS loop (`$S/spin3.cc`);
  - with `-cds-strict-cas-retry`.
- The branch only routes C++ FP RMWs into this existing shape. `-x100` finishes normally.
- The pattern (spinning on an FP RMW) is unrealistic.

## Triage (coordinator, 2026-12-10)
Clean. Merged: llvm21 fast-forwarded, lib-next updated (both files), regress 531/531 with the new plugin.
Pre-existing hang (spin loop around a CAS-retry loop under -g): unrealistic shape, not dispatched.
