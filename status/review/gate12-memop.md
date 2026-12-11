# Gate 12: memop race checks, ASLR env, mspace memset, compare.py streaming (branch fix10-memop)

Reviewed: `git diff 0287209..fix10-memop` (aaefae4, 6ffe8b8, acdae79, 0d33d60) in /home/bdemsky/mc/benchmarks/wt-fix10.

**Build.** I built the branch from `git archive fix10-memop` in scratch `src/`. The plugin was
lib-next/libCDSPass.so. "Old" below means lib-next/libmodel.so (next 0287209).

**Scratch directory:** /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate12/
- `r/` holds the reproducers and `run1.sh` (it builds once and runs the new and old libmodel with each option).
- `cmp/` holds the compare.py old-vs-new harness: `gen.py`, `fake_genmc.sh` and `cmpdrv.py`.
- `regress.log` is the full run.sh log.

## Verdict

**No major findings.** The memop rewrite is sound. Every reproducer reports a race exactly when a byte-wise check
would, in both -x and -g. run.sh passes 595/595.

## 1. Memop race checks (aaefae4): no missed or false races found

**The fast path is sound.** Within one call, `thread`, `currClock` and the thread's own clock are constant. Nothing
in the loop changes them: reportDataRace, expandRecord and fullRaceCheck* only allocate or write the record. So the
check outcome and the new shadow value depend only on the old shadow word.
- `last_old` is set only after a short-record check that stayed short. On the read side, it is not set when the
  read is expanded to a full record.
- Any race on that word was already passed to memopReportRace, which sets `alreadyHasRace`. Skipping the report on
  a later equal byte therefore matches "first race once".
- INVALIDSHADOWVAL (0x2) can never be a real shadow value, so it is a safe initial value.
- The fast path is not limited to neighbouring bytes, and that is also correct: the outcome is a function of the
  word alone.

**The rest of the logic:**
- Atomic-bit handling matches raceCheckWrite_*/raceCheckRead_* exactly. A write drops ATOMICMASK; a read keeps it.
- Race dedup uses only the backtrace (`race_hash`/`race_equals`). So one report per memop call is the same as what
  the old read path printed, even though the old read path never set `alreadyHasRace`.
- memopNextShadow looks the table up again exactly when `addr & 0xffff == 0`, which covers 64 KiB and 4 GiB
  crossings.

**Reproducers** (`r/*.c`). Each was run with -x10..50 and -g, new and old:

| test | race expected | new | old |
|---|---|---|---|
| boundary.c: memset/memcpy of [64K-3, 64K+7) with a store at 64K-3, 64K-1, 64K+4, 64K+6 | yes | race | race only at 64K-3 (byte 0) |
| boundary.c: store at 64K+7 (just past the end), or joined first | no | none | none |
| fullmid.c: memset over a byte with a 2-reader full record | yes / no (join) | correct | missed |
| manythreads.c: memcpy after 66 threads (shortOK false: every byte expanded) | yes / no | correct | missed |
| rdrd.c: concurrent memcpy reads in 2 threads (full records on every byte), then a plain store | yes / no | correct | missed |
| memmove.c: overlap, conflicting byte on the dst-only side, on the src side, or outside | yes / yes / no | correct | missed |
| atom.c: memset over a struct holding an atomic_int, then a release/acquire handoff and an atomic load | no bug | 0 buggy | **old: 50/50 false assertion (load reads the stale 5)** |
| atom.c -DRACE: an atomic store racing the memset | yes | race | missed |
| atomread.c: memcpy after an acquire of an atomic field (or a memset after it) | no | none | none |
| atomread.c -DRACE: a relaxed RMW not ordered before the memcpy | yes | race | missed |
| zero.c: size 0 memcpy/memset/memmove, memcpy(NULL,NULL,0) with racing stores | no | none | none |
| heapreuse.c: free then malloc+memset / calloc+read / plain stores in another thread | no | none | none |

**Size 0 and NULL_PAGE.**
- The `size == 0` early return is correct. A size-0 memop at a non-null address used to touch nothing either, but it
  did enter lookupAddressEntry; now it does not.
- NULL_PAGE is checked only on the start address. That is fine: a range starting at ≥4096 cannot end in page 0
  without wrapping.

**Minor: memory and time now scale with memop size (8 bytes of shadow per byte), as plain stores do.**
- `r/big.c` (malloc 64 MiB twice, memset, memcpy, -x3): new 3.4 s and 1.2 GB maxRSS; old 1.15 s and 157 MB.
- With 512 MiB buffers under `ulimit -v 8000000`, the new lib **segfaults** in raceCheckWriteMemop. The cause is
  that table_calloc→snapshot_calloc returns NULL and lookupAddressEntry stores through it. The old lib passes.
- This is the correct consequence of checking every byte, and a program doing the same with plain stores already
  crashed this way. But an out-of-memory shadow allocation is an unchecked NULL dereference: there is no message.
  The NULL handling in lookupAddressEntry/table_calloc predates this branch.
- Suggest a clear "out of shadow memory" fatal error. Also worth a check: whether any benchmark memsets hundreds
  of MB.

**Minor, constraint:**
- With more than 62 threads or clock > 2^25, every memop byte expands to a full record (snapshot_calloc plus
  arrays), which is about 60+ bytes per byte. This is the same per byte as the plain path. It only matters for large
  memops in programs with many threads.
- `recordCalloc` (datarace.cc:537) has a related latent bug: it `return`s from the whole loop at the first full
  record. It is dead code (no callers).

## 2. malloc.c (acdae79): correct, model memory only

- libmodel builds malloc.c with `-DMSPACES -DONLY_MSPACES`, and does not interpose malloc, calloc, realloc or free
  for the program heap. Program allocations are glibc's: sysfutex.cc wraps free and realloc only to call
  `forget_range`.
- The mspaces are sStaticSpace (model_malloc, the shared fork mspace) and model_snapshot_space (snapshot_*). Both
  hold model memory only. The change therefore cannot hide program-heap races, in the snapshot or the
  non-snapshot allocator.
- glibc's own calloc memset and realloc memcpy were never interposed (internal calls). Program heap behaviour is
  unchanged, as heapreuse.c confirms.
- `nm malloc.o` shows only `real_memcpy` and `real_memset`, with no memset or memcpy PLT reference. The fallback
  byte loops (used while real_* is NULL or 1 during bootstrap) use volatile, so the compiler cannot turn them back
  into memset calls.

## 3. main.cc (6ffe8b8): correct; one wording nit

- **The env cutoff in the commit message is off by one.** The cutoff is `n + 2 >= 65536`, so the re-exec is skipped
  with **more than 65534** variables, not "more than 65533" as the commit says. Tested with `r/envrun.py`:
  65533 and 65534 re-exec with ASLR off; 65535, 65536 and 70000 print the warning, keep ASLR on and keep every
  variable (C11TESTER and the last one). This is minor and only affects the commit message.
- **personality() is restored correctly on the skip path.**
- **parse_u64** rejects "", "-", "+", " 5", "0x", "0x0x5" and "0X0x5". "0x00x5" is rejected by the `*end` check.
  Decimal with leading zeros is accepted as decimal, and ERANGE is rejected. No issues.

## 4. compare.py (0d33d60): GenMC parse identical; C11Tester output cap changes a verdict

**The GenMC parse matches the old parser.**
- `cmp/gen.py` recorded real GenMC outputs (stdout, stderr, rc) for 120 random variants, which is 308 MB. They
  include rc 0/5/17/42 (errors, races, liveness) and synthetic/big0 at 100 MB of graphs, above the 32 MB cap.
- `cmp/cmpdrv.py` replays each recording through a fake GENMC into the old and the new `genmc_classes`. **The
  result dicts are identical for all 120**, including the error-message prefix on failure.
- **Parsing equivalence:**
  - The scan visits stdout and then stderr, the same order as `out = stdout + stderr`, so the first-match
    semantics of the "Number of ..." regexes are kept.
  - `newline=''` splits on \n, \r and \r\n like splitlines, and rstrip('\r\n') matches. The only theoretical
    difference is splitlines' extra separators (\x0b, \x0c, \x1c-\x1e, \x85,  ), which do not occur in graph
    lines.
  - A stdout with no final newline is no longer glued to the first stderr line. This is harmless.
- **Digest collisions:** blake2b-128 of `repr(list of (int,int,str[, 'w']))`. The repr is injective, and the
  collision probability is negligible.
- **Error reporting:** a GenMC failure still reports the last 500 characters. When the output is too big, those
  come from the 64 KB tails.

**Minor, verdict change: C11Tester output over 32 MB is now FAIL.**
- This is documented in the commit, but it defeats the test that motivated the change.
- C11Tester `-g -v1` prints about 100 bytes per execution (the program-output banner), so any run over about 330k
  executions crosses 32 MB.
- **synthetic/fib_bench0r** (525630 executions) does: `r/fib.out` passed 32 MB at execution ~330k. The full run took 525630 executions, 53 MB and 524 s. So at the default
  `--timeout 60` it times out either way. The FAIL only appears with `--timeout` ≥ ~530 or on a faster test of
  similar size.
- Before, these tests were compared (OK or DIFF). Now they are FAIL "c11tester output over 32 MB", unless the
  timeout hits first.
- Suggest scanning the C11Tester output the same way: the needed facts are the `TruSt: <x> executions: N` lines,
  "Deadlock detected", "C11Tester" and the tail. Alternatively, exempt the banner lines from the cap.

## Regression suite

`C11=<scratch build> CDSPASS=lib-next/libCDSPass.so test/regress/run.sh`: **595 passed, 0 failed**.

## Triage (lead, 2026-12-11)
- No majors. Merged into next as 16133cd.
- Batched minors:
  - out of shadow memory (snapshot_calloc NULL) needs a clear error instead of a segfault;
  - compare.py should stream C11Tester output, not cap it at 32 MB;
  - the commit message says 65533, but the cutoff is 65534;
  - recordCalloc is dead code.
- Constraint: more than 62 threads gives expanded records per byte.
