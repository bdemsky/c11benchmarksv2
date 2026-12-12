# Gate 53: TI-40 CDSPass change (forwardsTo through phis/selects/aggregates)

Diff: c11tester-llvm `8f86b6e..ti40-pass` (3fe24a2), worktree
`/home/bdemsky/mc/benchmarks/wt-ti40-pass`, plugin `build/libCDSPass.so` (built
after the last source edit).

**Verdict: no major introduced by this diff. Pass.** It found one pre-existing
soundness hole in the unchanged leaf rule. That hole is reachable from lib-next's
phi form already; the select form makes it reachable in one more shape. It
belongs in a new TI, not as a blocker for this diff.

## Checks run

- **Pass tests** (`wt-next/test/regress/run.sh wt-ti40-pass/test/regress/*.c`
  with the new plugin): 117 passed, 0 failed. The author reported 121. The
  difference is in counting only, with no failures.
- **Hand check of `pass-spin-cas-select.ll`:** exactly `@sel` and `@ins` are
  marked, as its header says.
- **Runtime regress** (wt-next, `CDSPASS=` the new plugin): 1718 passed, 0 failed.
- **Monotonicity spot-check:** -O1 IR, lib-next plugin against the new one, on
  162 compiles. These were the wt-next regress tests matching
  spin|cas|zne|loop|lock, plus the GenMC `saver/*/variants` and
  `data-structures/*/variants` tests. The IR is byte-identical except in 4
  files, where loops that were not marked before are now marked, all with
  `cds_spin_enter(i32 0, …)` (the GenMC CAS-retry rule):
  - spin-2cas0
  - spin-2cas-join20
  - spin-2cas-se0
  - spin-2cas10

  No loop that was already marked changed its marking or its report value.
- **Real-code corpus:** each file was compiled with the build's own
  compile_commands, with -O0 forced to -O1. The IR from the two plugins is
  identical in every file:

  | Source | Files | Marked loops |
  |---|---|---|
  | arangodb `lib/Basics` | ReadWriteSpinLock, ReadWriteLock, GlobalResourceMonitor, ResourceUsage | 1, 0, 1, 1 |
  | arangodb `arangod/RocksDBEngine` | RocksDBMetadata | 0 |
  | clickhouse `src/Common` | ConcurrencyControl, SharedMutex, MemoryTracker, ThreadPool, ProfileEventsCounters | 5, 1, 12, 12, 0 |

  The duckstation and pcsx2 compile_commands list only 10 third-party files,
  so they were not used. No real code gets a new marked loop.

## Soundness analysis of the walk

Every form forwardsTo accepts was already accepted by lib-next in an
equivalent phi form, with the same leaf rules:

- A select is an if-converted phi.
- A cast at any depth is equivalent to the old `stripCasts` on each phi
  incoming value.
- Following field i of a phi, select or insertvalue of `{T, i1}` values gives
  the same result as the scalar phi of field i.
- Only scalar values can be leaves. An aggregate header phi is always
  rejected, because the walk starts at Idx -1 and an aggregate is never a leaf
  of any kind. So no aggregate can carry a field from the previous iteration
  past `headerPhisOK`.
- A non-header phi in the loop cannot take values from a loop-exit path (SSA).

Answers to the specific questions:

- **Select condition ignored.** This is no new hole. A branch condition was
  never checked either, and `carriesLoad` walks a select's condition operand
  but not a branch's. So for read-carrying phis the select form is the
  stricter one. Measured:
  - `t_selcond` is the TI-40 join shape, with the branch on a relaxed load of
    another location. lib-next does not mark it; the new plugin does (-g 47 →
    8 complete, 12 blocked). The set of final x values is the same in all
    three builds: {3, 23, 43}.
  - `t_selcond2` adds (branch, expected value, final x) as the outcome. Both
    plugins mark it and the outcome set is the same as with spin-assume off.
- **trunc/sext of a flag.** REL_CASRES accepts only field 1 of a CAS, or a zero
  constant. In an iteration that writes nothing, every in-loop CAS flag is
  false, and every cast of 0 is 0. A trunc of the old value reaches field 0,
  which CASRES rejects. `t_flagcast`: the new plugin's IR and -g counts match
  lib-next's.
- **insertvalue carrying a previous iteration's field.** This cannot happen.
  Such a field would need an aggregate header phi, and those are rejected (see
  above).
- **Constant aggregate mixing a constant with a CAS result.** The constant
  field is a leaf like any constant: zero is accepted for CASRES, and anything
  else is rejected (`@bad_const` in the author's .ll).
- **A value read before the loop through a select or phi.** For the
  non-strict rule, `casRetryEntryOK` now walks select arms and rejects any
  instruction outside the loop (`@bad_entry`). For strict REL_LOAD and
  REL_CASCMP, a load before the loop that enters through an in-loop select was
  already accepted through an in-loop phi.

## Findings

### Pre-existing major (not this diff; file as a new TI): a CAS before the loop counts as a CAS result

`phiRelated` checks CAS leaves only with `atCAS(ptr)`, that is, "same address
as some CAS in the loop". So a header phi may carry the success flag (or old
value) of a CAS made **before** the loop as its latch value.

`carriedPhis` does not protect this case, because `carriesLoad` stops at
cmpxchg. The rule's own argument, "a failed in-loop CAS's flag is 0", does not
hold for a CAS before the loop, which is loop-invariant and may be true. An
iteration that writes nothing can then flip the phi from 0 to true, the body
behaves differently in the next iteration, and the block drops that
iteration.

Reproducers are in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate53/adv/`.
The harness, `harness_a.c`, has a thread that stores z = 1 and then runs
`assert(y == 0)`. It is run with `run.sh harness_a.c X.ll tag`, which does
`opt -passes=cds`, links, and runs `-g -M genmc`.

| Reproducer | lib-next | new plugin | spin-assume off |
|---|---|---|---|
| `a_direct.ll`: `P = phi [false, entry], [%f0, latch]`, where `%f0` is the pre-loop CAS flag and the body stores y when P is true | marked, buggy **0** | marked, buggy **0** | buggy **1** |
| `a_phi.ll`: the same, through a body phi | marked, buggy 0 | marked, buggy 0 | buggy 1 |
| `a_sel.ll`: the same, through `select %c, %f0, %ok1` | unmarked, buggy 1 | marked, buggy **0** | buggy 1 |

So the bug is lost with lib-next already, and the diff adds the select shape
to the forms that lose it. `t_preflag.c` is a C version of the same shape. At -O1 neither plugin marks
it (clang emits a different shape), so the -g run still finds the bug. This
hole has not been seen in C code compiled with either plugin, and none of the
real code above has a newly marked loop.

Suggested fix, outside TI-40: pass L to `phiRelated` and accept a CAS leaf
(field 0 or 1) outside L only when it is reached through P's entry edges. A
simpler alternative is to reject CAS leaves outside the loop for REL_CASRES.

### Minors

- `casRetryEntryOK` is now stricter in one case. An in-loop extractvalue of a
  CAS made before the loop used to be accepted as an in-loop leaf; it is now
  rejected, because the walk reaches the CAS outside the loop. This is the
  more correct behaviour, but it is a theoretical exception to "monotonic". It
  did not occur in the 162 + 10 compiles.
- `pass-spin-cas-select.ll` is checked only by hand. run.sh takes only .c and
  .cc files, so a regression in `@bad_*` would not be caught.
- forwardsTo does not follow `freeze` or multi-index extractvalue/insertvalue.
  This only loses marking (conservative); it is noted for completeness.

### Constraints

- The 4 newly marked GenMC saver loops are all report 0, the non-strict
  GenMC CAS-retry rule. That rule is already documented as lossy
  (ClStrictCasRetry comment). TI-40 widens where it applies, to match GenMC,
  but adds no new class of loss.
