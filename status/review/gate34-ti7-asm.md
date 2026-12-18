# Gate 34: TI-1 (CDSPass inline-asm atomics) and TI-7 (runtime external writes)

Diffs reviewed:
- pass: wt-asm-pass `asm-atomics` (094b9f2, cf84ce9, c130687) on llvm21 f2c166d
- runtime: wt-ti7 `ti7-asm` (7b36226, f11d30d, 4a6caa1; merge 288e160) on next c10acf4

Scratch and reproducers are in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate34/`:
- `asm/` holds the asm suite (`t*.c`, `one.sh`, `cmp.sh`, `res/`).
- `ext/` holds the external-write probes.
- `repro/` holds the reproducers for the findings below.

**Verdict:** two majors, one in each diff.
- **Pass (M1):** one class of asm is lowered with a wrong value.
- **Runtime (M2):** the attribution design gives randomized execution a false bug that -g does not report.

Everything else matched the author's claims.

## Majors

### M1 (pass): narrow constant operands of 64-bit locked ops are zero-extended; the assembler sign-extends them

`planAsm` accepts a `ConstantInt` source operand narrower than the instruction ("a constant in a register-or-immediate operand, `ir`, may be narrower than the instruction"). `emitAsmPlan` then widens it with `asmToInt`, which uses `CreateZExtOrTrunc`. With an `i`/`e` constraint the compiler prints an immediate. The assembler sign-extends imm8/imm32 for q-sized instructions, so the model and the hardware disagree:

```c
#define ADDQ(p, v) asm volatile("lock; addq %1,%0" : "+m" (*(p)) : "er" (v) : "memory")
#define ANDQ(p, v) asm volatile("lock; andq %1,%0" : "+m" (*(p)) : "er" (v) : "memory")
long cnt = 10, bits = -1;
ADDQ(&cnt, -1);      /* native 9;                     model 4294967305 */
ANDQ(&bits, ~0x10);  /* native 0xffffffffffffffef;    model 0xffffffef   */
```

Reproducer: `repro/m1_imm_sext.c`.

| Build | Result |
|---|---|
| Native | prints `cnt=9 bits=ffffffffffffffef` |
| New plugin, -O0 and -O1 | `cnt=4294967305 bits=ffffffef`, assertion fails (buggy 1/1) |
| `-mllvm -cds-asm-atomics=0` | correct |

The same happens at -O2 when a variable `int v = -3` is constant-propagated into the operand; at -O0 that variable form falls back. In the IR this shows as `cds_atomic_fetch_add64(p, i64 4294967295, ...)`.

`asm/t07_tricks.c` shows the same thing with a `(signed char)-2`: the model gives +254.

This is a silent wrong model on plausible code: an int literal passed to a generic 64-bit add/and/or/sub macro.

**Fix:** sign-extend a `ConstantInt` that came from an operand used as an immediate. The simplest safe rule is sext for every narrower `ConstantInt`. Alternatively, refuse (fall back) when the constant is narrower than the instruction and its sign bit is set.

A register operand cannot hit this: a 32-bit register with a q-suffixed instruction does not assemble, and the existing SB≠Bytes check refuses non-constants.

### M2 (runtime): attributing the external write to the observer lets the uninstrumented writer read its own overwritten value (randomized execution only; -g disagrees)

Setup (`repro/e1_ownstale.c` + `repro/native.c`, built as `libnative.so` without the plugin):
1. Main does `atomic_store(x, 1)`.
2. It calls the uninstrumented `native_store(&x, 2)`.
3. It does an atomic RMW on another variable (a scheduling point).
4. It does `atomic_load(x)` and asserts it reads 2.

Meanwhile a second thread does one relaxed `atomic_load(x)`.

On any hardware main reads 2, because it is its own latest store.

| Run | Result |
|---|---|
| Randomized execution, `-x 200` | **80/200 buggy**, all `v=1 seen=2` |
| `-g` | 2 complete, 0 buggy |
| `--no-external-writes` | 100% buggy (old behaviour) |

The buggy randomized executions all follow the same pattern:
1. The other thread's load runs first and adopts the external write as its own. It is a plain store by thread 2 with thread 2's clock.
2. Main is not hb-after that write.
3. Coherence therefore lets main's later load read its own older atomic store (1).

-g never produces this outcome, so a randomized execution-found failure has no -g counterpart.

This is the TI-2/TI-4 shape: refcount words touched both by a `.so` and by inlined code, where the thread that did the native RMW later does an instrumented load.
- Atomic RMWs are safe, because they read the mo-latest write.
- Plain atomic loads by the native writer are not.

The doc (agent-guide Pitfalls) says "other threads may still read older writes". It does not say that this includes the thread that made the store, which turns a fixed false bug into an intermittent one.

**Suggested fix (randomized execution):** treat the external write the way `check_access_width` treats a width change.
- The memory contents become the location's only visible write for every later read in execution order: forget the history, or mark older writes unreadable by later reads.
- Pass on the join of the forgotten writes' release clocks, like `convertLatestContents(curr, join)`.

This matches what x86 shows (the value was globally visible when it was observed) and what -g already does.

## Minors

1. **Pass: Linux `CC_SET` falls back.** `asmInsns` strips `#` comments but not `/* */`. Linux's `CC_SET(c)` emits `"\n\t/* output condition code " #c "*/\n"`, so `try_cmpxchg` and every `GEN_*_RMWcc` with flag outputs fall back to native. The fallback is correct and warned, but the most common modern Linux spelling is missed. Seen in `asm/t02_linux.c:36`: 55020 -g executions vs >70000 for the builtin.
2. **Pass: asm goto is invisible.** `asm goto` is a `callbr`, not a `CallInst`, so `lockedop; je %l[label]` (older RMWcc) is neither lowered nor warned, and `-cds-asm-notes` does not apply. Reproducer: `repro/goto.c` compiles silently. This contradicts the README's "any other inline asm ... with a warning".
3. **Pass: wide accumulator with `cmpxchgl`.** For `cmpxchgl` with a 64-bit `"+a"` operand, the old value is zero-extended. On success the hardware leaves RAX's upper half unchanged. The `ExpOp` width is not checked against `Bytes`, as it is for the source operand. `asm/t07_tricks.c` `cas_wide_eax`: the -g sets differ only here (and in M1). Refuse when the `ExpOp` type is wider than `Bytes`.
4. **Pass: flags across separate asm statements.** `asm("lock cmpxchg..."); asm("setz %0")` lowers the first and leaves the second reading flags clobbered by the instrumentation call, with no warning. The source is UB under GCC's rules, but it exists in the wild. Possible fix: warn on a flag-reading asm (`set*`, `j*`, `@cc`) with no flag-setting instruction of its own.
5. **Pass: `xchg`/`not` flags.** ZF/SF for `xchg`/`not` are computed from the new value, but neither instruction sets flags. The code is nonsensical, but refusing setcc after `xchg`/`not` is cheap.
6. **Pass: unused field.** `AsmOpnd::Referenced` is set but never read.
7. **Pass: `mov` loads and stores are not modelled.** ConcurrencyKit's `ck_pr_load_*`/`ck_pr_store_*` are `movl` with an `"m"` operand. They are warned and left native, so a ck-based program's loads and stores are not modelled (external writes catch the stores). Worth a README line, since ck is named as supported.
8. **Runtime: misleading note on instrumented programs.** The note says "code the model does not see stored it" when the program is fully instrumented:
   - -g with mixed-width atomics (`repro/s1_mixed.c`: an 8-byte store, a 4-byte store into its upper half, then an 8-byte load).
   - -g heap reuse through `calloc` (free does not forget in -g; `ext/s4_tls.c`).

   The adopted value is memory's and is more correct than before (`--no-external-writes` gives 0x1111111122222222 and calloc=3). So these are not wrong values, but the note sends users looking for uninstrumented code. Randomized execution is unaffected, because `check_access_width` and the forget-on-free path run first.
9. **Runtime: unmodelled-site note cap.** `asm_site_first` stops noting silently after 64 sites. Say "and more" once.
10. **Runtime: replay tests use a single thread.** The ext-write replay tests cover only a single thread. I checked two-thread recordings by hand (below), but a regress test for randomized execution→randomized execution and -g→-g with the external write made by another thread would pin this down.

## Constraints (by design, documented or worth documenting)

- **Lost happens-before.** An external write adds no hb and takes part in no race report. A race or stale read between uninstrumented and instrumented code stays hidden. It is documented in agent-guide Pitfalls and visible through the once-per-run note and the summary count. Acceptable, but see M2 for the converse problem.
- **Same-value stores.** A store by uninstrumented code that writes the value the model already has is never seen, and the read keeps the old write's hb. This is inherent to value comparison.
- **-m pruning.** After `-m` collects a location's last write, that location stops detecting external writes until its next write, because `removeAction` drops the map entry. These are missed detections, not false ones.
- **Mixed widths in -g.** These were already unmodelled (a narrow-then-wide load reads the narrow write). External writes do not make that worse.

## What was checked and passed

### Asm lowering correctness

I wrote 13 programs (plus splits) from real sources. Each has a `-DBUILTIN` twin using `__atomic`. Each was run at -O0, -O1 and -O2, with randomized execution `-x 400 -v` (outcome set) and `-g -v` (count and outcome set):

| Program | Source idioms |
|---|---|
| t01 | Chromium/YugabyteDB atomicops: CAS32/64 with `"=a"` and `"0"`, `xchgl %1,%0` with an `"m"` input, `lock xadd`, `mfence` |
| t02a/b | Linux: LOCK_PREFIX with `.smp_locks`; add/sub/inc; dec_and_test with `sete` to `=qm` and the old form; `=@cce`/`=@ccs`; `subq`+`=@cce`; xadd; `cmpxchgb`/`w`/`l` with `"=a"`; `try_cmpxchg` with `=@ccz`; `xchgb %b0` and `xchgw %w0` |
| t03a/b | boost.atomic x86: CAS 8/16/32 with `sete`; xadd 16/32; xchg 32/64; opaque add/and/or/xor/not with named operands; `=@ccz`; `setnz` |
| t04 | DPDK: cmpset32/16 with `"=a"(res)` + `sete` and `"=m"`/`"m"`; inc/add with `"=m"`; dec/inc_and_test 16/32; xchg; `rte_smp_mb` (`lock addl $0,-128(%rsp)`) in a store-buffering litmus |
| t05 | ConcurrencyKit `ck_pr`: `cas_32`/`cas_8` with `"=a"(bool)` + `setz`; `fas`; `faa_64`; `inc_32_zero` with setz into `"=m"(*r)`; `dec_is_zero` with `"=rm"`; `add_16 "iq"`; `or_8`; fence store-buffering; pause |
| t06 | Store-buffering ×5: `mfence`; `lock addl $0,-4(%rsp)`; `lock orq $0,(%rsp)`; the `""` barrier and `lfence; sfence` (must stay no-ops, and do) |
| t07 | Operand tricks: reversed `xchg` operands; `(%1)` and `lock\n xaddl %0, 0(%1)`; struct-field `"+m"`; `"+a"`+`setz` with two outputs; `=@ccnz` on `cmpxchgw`; the M1 and minor-3 cases |
| t08 | xchg + `rep; nop` TTAS spinlock |
| t09 | `-masm=intel`: `dword ptr [%1]`, `qword ptr`, `word ptr` with an immediate, `{att\|intel}` alternatives |
| t10 | Forms that must fall back |
| t11 | Chromium CAS spinlock + pause, dec_and_test refcount, xchg message passing |

Results:
- **Matching programs:** every program except t07 has identical -g counts and identical -g outcome sets between asm and builtin at all three -O levels. Each asm randomized execution outcome set is a subset of the builtin -g set, and there are 0 buggy executions everywhere.
- **t07:** the only differences are M1 and minor 3.
- **t02 (unsplit):** differs only because `try_cmpxchg` with the CC_SET comment falls back (minor 1).
- **t08/t11 at -O0:** `-g` stalls after one or a few hundred executions, identically for asm and builtin, so this is not caused by the diff. Their -O1/-O2 runs match.
- **Fallbacks (t10):** each of these is left native with one warning per site, and with `-cds-asm-notes` gets a runtime note: `lock cmpxchg16b`, `lock bts` + `=@ccc` (folly `atomic_fetch_set`), non-locked `cmpxchg`, two locked ops in one asm, ck's `cmpxchg; mov; setz`, boost's `movl; 1: ...; lock cmpxchg; jne 1b` loop, and `movl` loads and stores. The IR confirms the asm calls remain. A trailing or dangling `lock` makes `asmInsns` fail, which also falls back. I found no wrong lowering among the unrecognised forms; the only silent case is asm goto (minor 2).

### No change without asm or uninstrumented code

- **IR identity:** I compiled all 427 GenMC corpus variants at -O0/-O1/-O2 with the old and new plugins: 1281 of 1281 instrumented IR outputs are byte-identical.
- **Randomized execution schedules:** for 69 corpus programs (11 of the 80 sampled did not compile with my include flags), `-x 30 --seed 7 --trace-hash` gives identical per-execution hashes and counts on lib-next (c10acf4) and ti7-asm, with 0 external writes.
- **-g counts:** the same 69 programs, built with the new plugin, give identical -g complete/blocked/buggy/pruned counts on the old and new runtimes, with 0 external writes.

### Regression suites

| Suite | Plugin | Result |
|---|---|---|
| `run.sh` (wt-ti7) | old (lib-next) | 1256 passed / 0 failed |
| `run.sh` (wt-ti7) | new | 1256 passed / 0 failed |
| Pass's `test/regress` on the ti7 runtime | new | 104 / 0 (the author's 1357 total ≈ 1256 + 101) |
| `test/hybrid/fork-replay.sh` | new | 42 passed / 0 failed |
| `test/trust/window-scripts.sh` | new | 5 / 0 |

### ABI

- **New plugin + old runtime (lib-next):** asm programs build and run with identical -g counts (t01: 312). A `-cds-asm-notes` build links through the weak reference and runs; the notes are simply absent. The pass's regress suite on the old runtime gives 96/104; the 8 failures are all in the two tests that need external writes or `--no-external-writes` (`pass-asm-optout`, `pass-asm-unknown`).
- **Old plugin + new runtime:** `run.sh` 1256/0 (above).

### External-write semantics probes (`ext/`)

- **Value correctness:**
  - I found no case where the comparison adopts a value the model should not give.
  - The obj_last_wr_map entry is set in `add_write_to_lists`, and every write is stored to memory by `write_plain_value`, or created from memory (NA conversions).
  - It is a `LocationMap`, which is snapshot-allocated: rolled back with the fork snapshot, so -g revisits, windows, restores and fork mode see a consistent memory and map.
  - `removeAction` and `forget_location` keep it free of dangling pointers.
- **Memory operations:**
  - `memset`/`memcpy`/`bzero` are interposed and set the plain-store shadow.
  - `free`/`munmap` forget the location in randomized execution.
  - `realloc` was checked.
  - TLS reuse across threads gives no external write.
  - The runtime's own raw stores to program words (pipe words, the futex sequence words, mutex word init, pthread_once) store the value the model holds.
- **Windows:** `--window 5` and `--window 3` sessions with an external write run, count it, and report consistently (`ext/e2_win.c`).
- **Replay:**
  - Two-thread recording `ext/e1`: 30 randomized execution scripts replay with matching trace hashes (randomized execution→randomized execution).
  - -g scripts replay under randomized execution (-g→randomized execution) and under `-g --replay` (-g→-g) with matching hashes.
  - Scripts name the write `rf=plain:2`.

### Performance

The change adds one hash put per write and one lookup plus a memory read per atomic access. `convertExternalWrite` is O(threads). I saw no quadratic or 10× behaviour.
