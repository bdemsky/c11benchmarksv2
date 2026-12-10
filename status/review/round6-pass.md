# Round 6 review: CDSPass (llvm21 at d4d0ad8)

Plugin: `/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so`. Runtime: `/home/bdemsky/mc/benchmarks/wt-next`
(458bfd9). Scratch and reproducers:
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review6-pass/`
(called `$S` below).

`$S/run.sh FILE OPT "C11TESTER options" [cflags]` is the round-5 helper:
- It compiles FILE at `-OPT -g -fpass-plugin=<plugin>`: `.c` with clang-21, `.cc` with
  clang++-21 -std=c++20.
- It prints the number of spin and ZNE marks.
- It runs the program under `ulimit -v 8000000` and `timeout -s KILL 120`.

In random mode (`-x`), a data race is printed as "Data race detected" but is not counted
in "buggy executions", so races are counted by grepping that line.

## Result: 2 major and 1 minor in the pass; 1 major in the runtime

## Major (pass)

### 1. Floating-point `fetch_add`/`fetch_sub` (`atomicrmw fadd/fsub`) is left native: false assertion failures, and the model never sees the RMW

- Location: `CDSPass.cpp` `instrumentAtomic`, the `AtomicRMWInst` branch. "Only xchg may
  operate on non-integers; other unsupported ops (floating-point ops, ...) are left native."
  `atomicLeftNative` also lists them, so the only effect there is that the loop is not marked.
- Why it matters: with clang, libstdc++ 15 implements `std::atomic<float/double>::fetch_add`,
  `fetch_sub`, `+=` and `-=`, and the same members of `std::atomic_ref<float/double>`, with
  `__atomic_fetch_add` (`__fetch_add_flt`, `if constexpr (__atomic_fetch_addable<_Tp>)`).
  Clang lowers that to `atomicrmw fadd` at every optimization level. The README's list of
  accesses left native mentions only sizes, vectors, non-scalar types and address spaces, not
  this.
  - The RMW changes memory, but the model's store history does not have it.
  - A later model load reads the last model store, so the increments are lost.
  - The RMW is also no synchronization or race event.
- Reproducer: `$S/fadd2.cc`. Two threads each `sum.fetch_add(...)` on `std::atomic<double>`
  after `sum.store(0.0)`, then `assert(sum.load() == 3.0)`. The program is correct.
  - `$S/run.sh $S/fadd2.cc O0 -g` (likewise -O1 and -O2): `[BUG] Abort`, buggy 1. The
    program prints `sum=0`.
  - `$S/fadd4.cc`, the same with `std::atomic_ref<float>` `fetch_add`/`fetch_sub`:
    `[BUG] Abort` at -O0 and -O2. Native build: the assertion holds.
  - Without the initial `store` (`$S/fadd.cc`), the load happens to read real memory and the
    run passes, but with 1 execution: the interleavings of the RMWs are never explored.
  - C `_Atomic float x; x += 1` is not affected: clang emits a cmpxchg loop for it
    (`$S/fadd.c`).
- Fix direction: before instrumenting, expand FP `atomicrmw` (fadd, fsub, fmax, fmin,
  fmaximum, fminimum) into a load plus a strong-cmpxchg loop. LLVM's
  `expandAtomicRMWToCmpXchg` in `Transforms/Utils/LowerAtomic.h` does this. The CAS then
  goes through `cds_atomic_compare_exchangeN_v1` as usual. Alternatively, add runtime entry
  points. Keep `atomicLeftNative` in step with whichever is done.

### 2. Masked vector loads and stores (`llvm.masked.load/store/gather/scatter`) are not instrumented: missed races with -mavx2 / -march

- Location: `CDSPass::runOnFunction`. Only `LoadInst`, `StoreInst` and `MemIntrinsic` are
  collected. The masked memory intrinsics are calls, so they go unreported. The
  `sanitize_thread` attribute does not stop the loop vectorizer from if-converting a
  conditional store into `llvm.masked.store` when AVX is available.
- Reproducer: `$S/mask.c`. t1 runs `for (i..64) if (c[i]) a[i] = x;` (noinline, restrict).
  t2 sums `a[]`. This is a real write/read race.
  - `$S/run.sh $S/mask.c O3 -x20` (no -m flags): 2 races reported.
  - `$S/run.sh $S/mask.c O3 -x20 -mavx2`: 0 races, 20 bug-free executions. `-g`: 1
    execution, 0 buggy. The IR has 9 `@llvm.masked.store.v8i32` calls and no cds call for them.
  - The same happens at -O2 with `-mavx2` and with `-march=x86-64-v4`.
  - Control: the race is found when no masked store is formed.
- Realism: code built with `-mavx2` or `-march=native` (KataGo, ClickHouse and other
  benchmarks use AVX2 flags) gets conditional-store loops vectorized this way. Masked loads
  (`if (c[i]) s += a[i]`) lose their reads the same way, and with AVX-512 so do
  gather/scatter.
- Fix direction: before each masked intrinsic, emit per-lane conditional `cds_loadN`/
  `cds_storeN` calls (extract each mask bit and branch, or loop over the lanes). Reporting
  every lane unconditionally would create false races on lanes that are not written.

## Major (runtime, not the pass): `__libc_single_threaded` stays 1 after `pthread_create`, so libstdc++'s inlined `shared_ptr` code makes plain refcount updates: false data race

- Probe `$S/st.c` prints `__libc_single_threaded` to stderr. Under the model it prints
  before 1, after create 1, after join 0. Native glibc prints 0 after create. The model
  starts the real thread only later.
- libstdc++ (`__is_single_threaded()`, inlined into the program) then increments
  `_M_use_count` with a plain store (`store i32 2`, preceded by `cds_store32`). The program
  thread already running does an atomic acquire load of both counts at once (GCC 15's
  `_M_release` fast path: `cds_atomic_load64`). The model reports a race between them.
- Reproducer `$S/sp2.cc`: `make_shared`, then two `std::thread`s that each capture the
  `shared_ptr` by value. This is a correct, very common program.
  - `$S/run.sh $S/sp2.cc O2 -g` (likewise -O0): `[BUG] Data race @ ...029 (write in
    thread 1 / read in thread 2)`, buggy 1.
  - `-x100`: "Data race detected" as well.
  - `$S/sp2b.cc` sets `__libc_single_threaded = 0` at the top of `main`: 8 complete
    executions, 0 buggy.
- Other inlined libstdc++ code reads the same flag (for example the `ios_base::Init` and
  locale refcounts).
- Fix direction (runtime): clear `__libc_single_threaded` in the model's `pthread_create`,
  as glibc does.

## Minor

### 3. A plain load is elided when a narrower store to the same address follows: a missed race

- Location: `chooseInstructionsToInstrument`, `WriteTargets.count(Addr)`. A load is dropped
  if a later store in the same region uses the same pointer value. The sizes are not
  compared. ThreadSanitizer has the same heuristic.
- Reproducer: `$S/elide.c`. t1 copies an 8-byte header (`load i64 @h`) and then sets
  `h.flags = 1` (`store i8 @h`). t2 writes `h.len` (bytes 4..7).
  - -O1 and -O2, `-x50`: 0 races. `-g`: 0 buggy. The load has no `cds_load64`.
  - `$S/elide2.c` (the same without `h.flags = 1`): the race is reported.
- Why minor: it needs a wider read followed by a narrower write through the same pointer
  in one block (header or union snapshots).
- Fix: elide the load only if the store's size covers it (compare
  `getTypeStoreSize` of the two accesses).

## Checked, no problem found

All runs used `-g`, `-x`, or both, at -O0 to -O3 unless stated, with a correct version and a
planted bug.

- **std::atomic of every scalar width** (`$S/types.cc`). The types are bool, char, short, int,
  long, pointer, float, double, and 2/4/8-byte structs. Each is exercised with store,
  exchange, strong CAS and a weak CAS loop, used as a release publish (44 tests).
  - Correct version: 0 buggy (`-x200`).
  - Relaxed version: 44/44 races found at each of -O0 to -O3.
  - The 16-byte, `long double` and odd-size atomics become libatomic calls or are left
    native, as documented.
- **atomic_ref<int>** (`$S/aref.cc`): bug found at -O0 and -O2. Correct at -O2. -O0 is the
  known unmarked loop.
- **atomic wait/notify** (`$S/wait.cc`).
  - With a seq_cst store: 53 complete, no bug.
  - With a release store before `notify_one`, -g reports a deadlock. That is a real lost
    wakeup under C11. libstdc++'s waiter count is a store-buffering pattern (the release
    store and then a seq_cst load of `_M_wait`, against the waiter's seq_cst `fetch_add` and
    then its load). The kernel futex hides it on hardware. It comes from the library and the
    model, not the pass.
- **memset/memcpy over atomics** (`$S/mset.c`, struct sizes 8, 16, 260, -O0 to -O3): the
  later atomic loads see the memset and memcpy values.
- **Bitfields next to atomics** (`$S/bitf.cc`): bitfield accesses stay on their own storage
  units. No false race or bug.
- **setjmp/longjmp** out of nested functions with weak-CAS loops (`$S/sj.c`): no bug.
  `cds_func_entry`/`exit` are no-ops in the runtime, so skipped exits do not matter.
- **musttail with atomics and a weak CAS** (`$S/mtail.c`): compiles at -O0 and -O2.
- **Coroutines, lambdas, templates, thread_local, a global constructor, a function-local
  static** (`$S/misc.cc`): correct at -O0 to -O3 with -x200 (and with -g at -O2/-O3); the
  planted race is found at every level.
- **Weak CAS across coroutine suspensions** (`$S/corocas.cc`): 1172 complete, the same at
  -O0 to -O3.
- **Thread started from a global constructor** (`$S/gctor.cc`): -O2 correct. -O0 is the
  known unmarked std::atomic loop.
- **`__sync_*` builtins and `atomic_flag` spinlocks** (`$S/sync.c`): 12 complete with no
  bug at each level; the relaxed-release bug is found at each level.
- **READ_ONCE/WRITE_ONCE style volatile mixed with plain initialization** (`$S/vol.c`): no
  bug at any level.
- **Weak CAS success flag**:
  - Single-attempt trylock whose wrong assumption needs a spurious failure (`$S/try1.cc`,
    `$S/try2.c`): found at -O0 to -O3.
  - The runtime always writes `*ok`, as a `uint8_t`, matching the i8 slot.
  - The pass runs last, so only codegen and the LTO post-link pipeline see the slot. The
    slot escapes into the call, so no load of it can be forwarded or hoisted.
- **LTO**. There is no lld here, but `-flto=full` and `-flto=thin` work with the default
  linker through LLVMgold.
  - Instrumentation is done in the pre-link compile.
  - `$S/lto_a.c` + `lto_b.c`: a race across modules is found, and the correct version is
    clean, at -O0 to -O3.
  - The whole regress suite with `CC="clang-21 -flto=thin"`: 513 passed, 2 failed. Both
    failures are count differences in weak-cas-lone-retry.c (1 complete and 3 blocked
    instead of 8). ThinLTO's pre-link pipeline does not unroll the outer `for`, so the CAS
    loop takes the marked shape. The verdict is the same, so this is a reduction difference,
    not a finding.
- **Compile robustness**: sqlite3 amalgamation, `-DSQLITE_THREADSAFE=1`, at -O0 to -O3: all
  compile.
- **std::latch, call_once, binary/counting_semaphore** (`$S/lib.cc`, `$S/sem.cc`):
  - The only report is the shared_ptr race above.
  - `sem.cc` is clean under -x200.
  - `sem.cc` does not finish within 120 s under -g, because its retry loops are not marked
    (the known unreduced-loop case).

## Triage (coordinator, 2026-12-10)

## Triage (coordinator, 2026-12-10)
Rerun by me: fadd2 O1 -g false Abort; mask O3 -x20: races found without -mavx2, none with; sp2 O2 -g
false race. All confirmed.
- 1, 2 MAJOR, 3 minor (cheap): dispatched to fix6-pass.
- Runtime shared_ptr (__libc_single_threaded) MAJOR: coordinator fixes on next.
