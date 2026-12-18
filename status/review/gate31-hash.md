# Gate 31: trace hashes that do not depend on libmodel's build (gate 29 M1)

Branch trace-hash in wt-hash, `git diff 8cd89a8..trace-hash` (commit 0fb9c8f). This is the only review this diff gets.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate31/` (below: `$G`). The test programs are in `$G/t/`. Each layout variant keeps its sources and `libmodel.so` in its own directory (`$G/V`, `$G/W1`, `$G/W2`, `$G/D`); I deleted the object files.

## Verdict

**The diff does what it claims for data-layout and code-size changes:**
- My own variant V (different paddings, `Thread` 200 bytes larger, `-O1` instead of `-O3`) replays 510 of 511 scripts with `trace hash matches`. The one failure is the known tw `r8` (gate 29 m5), which fails the same way on wt-hash itself.
- `-g` counts are unchanged. Randomized execution schedules are unchanged. Real benchmarks give identical results.
- The zone reservation and the 16 KB alloca break no program at the default limits.

**One major (M1).** The alias table overflows silently once an execution has made about 24.5 K libmodel objects. Mutexes are never marked dead, so object churn fills it. From then on, the hash depends on libmodel's build again.

**One constraint that the documentation overstates (C1).** The hash survives changes to libmodel's layout. It does not survive changes to libmodel's own mappings, or to its use of the glibc heap.

## Runs

| check | result |
|---|---|
| `test/regress/run.sh`, all 347 files, CDSPASS=lib-next, 3 shards | **1029 passed, 0 failed** (328 + 364 + 337) |
| `test/hybrid/fork-replay.sh` | **38 passed, 0 failed** |
| Stability: `stab.sh` (the author's), record with wt-hash, replay with wt-hash, V, W1 and W2; 30 programs, 511 replays per lib | wt-hash 510/511, **V 510/511** (only tw `genmc/r8.scr`, m5). W1 470/511, W2 450/511 (see C1). |
| `--record` diff against lib-next: 7 programs (msqueue.c, names-pool.cc, tw.c, sleepy.c, probe.c, fd-pipe-mp.c, tl2.c). Randomized execution `-x30 --seed 7 --epoch …`; `-g` capped at 60 s (first 2000 common scripts). Addresses, `expect-hash`, the build line and the `-g` epoch were normalized. | **0 differences** in 14 × (30 or up to 2000) scripts. Counts are the same. The only textual change: lock comments on libmodel's own statics now read `libmodel+0x…`. |
| Real benchmarks: existing instrumented binaries, swapped with LD_LIBRARY_PATH (the change is runtime-only), `-x1000 --seed 5 --epoch 1e12:1e12` | shadPS4 pthread: 156/1000 deadlocks on both. PCSX2 mtgs: 441/1000 deadlocks on both. shadPS4 audioout: 0/1000 on both. The outputs are identical once addresses are normalized. Time is within 4 %. |
| shadPS4 pthread `-g -v1`, until the harness ends | both: 188 executions, 155 complete (32 blocked), 1 deadlock; 446 s vs 447 s. No crash on either. |

## Major

### M1. The alias table overflows silently; mutex entries are never released

`tab` holds 32 K slots and refuses new entries at 24 576 (`TAB_LIMIT`). Three things fill it:
- Every `mutex_init` and `spin_get` adds an entry for a new `snapmutex`.
- So does every `cond_init`, and every `Thread`.
- Nothing ever frees a mutex entry:
  - `pthread_mutex_destroy` is a no-op;
  - `forget_range` (on free or munmap of the program's block) removes the map entry but leaks the `snapmutex` without calling `trace_hash_forget`;
  - re-initializing the same `pthread_mutex_t` leaks the old one.

  Even dead entries (conditions) keep their slot: `trace_hash_forget` writes a tombstone, and nothing reclaims tombstones.

Once the table is full:
- `trace_hash_alias` returns without registering anything.
- Every later mutex or condvar is hashed as its raw libmodel heap address (`v ^ 'OV'`).
- So the hash depends on libmodel's build again.
- Nothing warns about it.

Malloc/free churn of objects that contain a mutex is common: queue nodes, per-request objects, and connection objects. It reaches the limit with about 12 K objects in one execution.

Reproducers (`$G/t/`):

```
# churn.c: 2 threads x N x {malloc, pthread_mutex_init, pthread_cond_init, lock/signal/unlock, destroy, free}
clang-21 -O1 -g -fpass-plugin=$CDSPASS -DN=15000 churn.c -o churn15000 -L$WT -lmodel -lpthread
LD_LIBRARY_PATH=$WT C11TESTER="-x2 --seed 3 --record r%d.scr" ./churn15000
LD_LIBRARY_PATH=$G/V C11TESTER="--replay r1.scr" ./churn15000
#   -> trace hash differs (N=5000: matches)
# manymutex.c: a static array of N mutexes, each initialized and locked once
#   N=20000 matches under V; N=40000 -> trace hash differs
```

Suggested fix:
- Call `trace_hash_forget(m)` wherever a mutex or condvar map entry is dropped: in `forget_range` (both branches), and in a re-init that replaces an existing entry.
- Reclaim `K_DEAD` slots, for example by rehashing without tombstones when `tab_used` reaches the limit.
- If the table still overflows, print a one-time note: "trace hash depends on the libmodel build from here".

## Constraints

### C1. The hash survives libmodel's layout, not libmodel's mappings or glibc-heap use

`tracehash.h` says "an execution with the same schedule has the same hash under any libmodel build". That holds only while libmodel makes the same sequence of mmaps and glibc mallocs before and among the program's own allocations. The reason: program addresses outside the zone are hashed as they are. That covers thread stacks, thread TLS, large mallocs and the brk heap.

| variant | change | stab failures |
|---|---|---|
| **W2** (`$G/W2`) | one extra `mmap(0, 1 MB)` in `createSharedMemory` | 61 of 511 replays fail: names-pool.c, names-pool.cc and probe.c, all 20 scripts of each |
| **W1** (`$G/W1`) | one extra `__libc_malloc(4000)` in `createSharedMemory` | 41 of 511 replays fail: names-pool.cc and probe.c |

`$G/t/tlsbig1024` (a thread stack local and a TLS address hashed as values) also fails under W2.

These are realistic libmodel changes:
- a new non-fixed table;
- a change to the size of `SHARED_MEMORY_SLOT`, `STACK_SIZE_DEFAULT` or the snapshot heap;
- an mspace segment growth at a different moment;
- a new `fopen` or `strdup` at init, or a new real helper thread.

The failure is reported as "the tool changed", so it is not mistaken for a program change. But every `exact` scene is lost again.

Recommendations:
- Fix the comment (and `doc/scripts.md`) to name this limit.
- Keep libmodel's own mmaps at fixed addresses, as conflicts.cc and trace.cc already do.
- Consider a regression test that builds a W2-style variant.

### C2. The zone costs about 262 MB of address space

The smallest `ulimit -v` that runs a trivial program:
- lib-next: about 655 MB;
- wt-hash: about 918 MB.

Between those limits wt-hash fails at startup with "cannot reserve the model's snapshotted heap (390 MB of address space)", where lib-next works. This makes no difference under the harnesses' 4, 6 and 8 GB limits. Possible improvement: skip the reservation when `RLIMIT_AS` is below a few GB.

### C3. The zone changes where programs can map

| what the program does at top−200 MB | lib-next | wt-hash |
|---|---|---|
| `MAP_FIXED_NOREPLACE` | ok | EEXIST |
| mmap with that address as a hint | ok | placed elsewhere |
| `MAP_FIXED` | ok | ok (it silently replaces the reservation) |

These still work on wt-hash:
- a 4 GB `MAP_NORESERVE` mmap;
- `dlopen` of libLLVM (138 MB) later;
- linking libclang-cpp, libLLVM and webkit2gtk (132 libraries, so the fallback path past 256 MB). Those builds replay with `trace hash matches` under V.

There is no overlap with 0x1000…, 0x1100… or 0x1200… (the conflict and trace tables), nor with the 0x6000… shared-memory hint. The zone sits just below ld.so, at about 0x7fffe7e00000.

### C4. With `ulimit -s unlimited` (the kernel's legacy bottom-up layout), the zone does nothing useful

- `top` becomes the end of the program's brk heap, so 256 MB below the PIE image is reserved. That is harmless.
- Libraries and later mappings go upward from 0x1555…, so hashes depend on libmodel's size as before: `$G/t/biglib0` matches under wt-hash and differs under V.
- This is not a regression, but it is undocumented.

With ASLR on (`--keep-aslr`), nothing is reserved, and the run behaves as on lib-next ("ASLR on: hashes may differ between runs").

### C5. Threads lose 16 KB of usable stack

`pthread_attr_setstacksize` is ignored on both libs: every thread gets a default-size real stack. So `PTHREAD_STACK_MIN` and 64 KB attributes do not overflow.

The alloca does cost 16 KB. I measured the maximum recursion depth of a thread (`$G/t/smallstack.c`, 1000-byte frames):

| `ulimit -s` | lib-next | wt-hash |
|---|---|---|
| 8192 | 8055 | 8040 |
| 1024 | 998 | 982 |
| 64 | 52 | 37 |

Only under small `ulimit -s` limits (64 KB or less) does this turn a passing program into a SIGSEGV. Examples: `-s 64` at depth 40, and `-s 32` at depth 12.

## Minor

- m1: libmodel statics that the program uses as locations get first-use ordinals: `tj_done[c]` (timed joins), and a futex/sleep mutex and condition in libmodel's `.bss`. `tj_done[c]` could be keyed by `c` (TH_THREAD-like) rather than by ordinal. I found no collision.
- m2: `MAX_LIBS` is 128. With more libraries (webkit2gtk alone pulls 132), the libraries past the 128th are hashed as raw addresses inside the zone. Their place depends on libmodel's size if they load after it.
- m3: The alloca only pads when `sp` is within 16 KB above the target. With a static TLS larger than about 14 KB, there is no pad, and thread stack addresses depend on libmodel's frame depth again. (`tlsbig32768` still matched under V, but only by luck of frame sizes.)
- m4: `_exact` says "the tool changed" whenever the libmodel IDs differ, even if the program's behaviour also changed (an environment or input difference). The wording could say "possibly".
- m5: `model_reserve_lib_zone` ignores mmap failures but still sets `zone_lo`/`zone_hi`, so a partially reserved zone is treated as complete (only stability is at stake).
- m6: Recording a script now changes its comments for libmodel-owned locks: `lock libmodel+0x…` instead of a raw address. This is harmless.

## Hash correctness (no collision found)

- **Mutexes and condvars** collapse only if their `pthread_*_t` addresses are equal, which is the same rule as raw program addresses.
- **Namespaces are kept apart:** the mutex, condvar, thread, ordinal, library, TLS and stack keys are XORed with distinct constants. Raw program addresses have their top 17 bits clear.
- **The dropped thread-create value** was `&params` on the creator's model stack. Neither the start routine nor the argument was ever hashed, so no real difference is lost: the child's actions carry it.
- **Ordinals in `-g` and in sessions:** the ordinal table is rolled back by the fork snapshots.
  - The `-g` scripts replayed in fresh processes match their in-run hashes (stab genmc, r1–r8, every program).
  - fork-replay (fork mode against replay) passes 38/38.
- **Size:** the table is bounded (512 KB `.bss`), but it overflows (M1).

## Performance

No quadratic or 10× effect:
- the churn test runs 0.19 s against 0.14 s on lib-next;
- the benchmarks are within 4 %.
