# Gate 10: hybrid step 1, randomized execution as a function of a seed (branch hyb1-seed)

Reviewed: `git diff 6c88472 274a42d` in /home/bdemsky/mc/benchmarks/wt-hyb1, three commits:
- 9e9b657: PRNG, epoch, trace hash, ASLR re-exec
- 4b2ba8c: sysfutex static pool
- 274a42d: seeding the program's random/drand48

Design: mode-switch-design-v3.md §4 and §7 step 1.

**Build.** The worktree's libmodel.so was up to date (`make -q` returned 0). The plugin was
lib-next/libCDSPass.so. For comparison, the parent commit was built with `git archive 6c88472` into
scratch `base/`.

**Scratch directory:** /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate10/
- Reproducers are in `rx/` (re-exec), `th/` (trace hash) and `perf/`.
- Sweep results are in `det/`, `g/` and `cmp-*.txt`.

## Verdict

**There is one major finding:** after the re-exec, the process name is `exe`. Fixing it is cheap.
Everything else on the bar holds:
- Regress is green.
- -g counts did not move.
- compare.py gives the same results.
- Randomized execution throughput did not drop.
- Closed runs repeat exactly, and `--exec i` reruns any single execution.

There are seven minor findings and five constraints.

## What was checked (all reproduced)

| Check | Result |
|---|---|
| `test/regress/run.sh` (lib-next plugin) | **547 passed, 0 failed** |
| -g counts, base vs new, on every -g/-G EXPECT option set of regress (219 sets) | All `TruSt: ... executions` lines are identical, except `random-g.c`, which is intended: base had 0 complete and 1 buggy, new has 2 complete and 0 buggy, because base reseeded `random()` from the clock |
| `compare.py` on genmc tests/correct/litmus, base and new | Identical: OK 164, SKIP 1 |
| Same seed in two processes (`--seed 0x77 --epoch 1000000:2000 --trace-hash`) on every randomized execution EXPECT option set (166 sets) | All hashes are equal, except `fd-pipe-full-fork.c`, whose forked native child runs natively; that test is not closed, as expected |
| `--exec 3` against execution 3 of the full run (152 sets) | All equal |
| `--exec i` for i = 1..12 on 12 tests whose executions end by deadlock or assertion (`dl-rwlock-random`, `fd-poll-race-deadlock`, `dl-once-barrier-random`, ...) | All equal |
| Main-stack and heap pointers stored in atomics (`th/th2.c`), run from an absolute path, with extra env vars, with a longer argv, with more args, with `--exec 1`, and under `setarch -R` | Same hash in all runs |
| Native fork child that re-execs itself (`rx/fk.c`) | Inherits ADDR_NO_RANDOMIZE, does no second re-exec, and does not see the guard |
| Deleted `/proc/self/exe` (fexecve of an unlinked copy, `rx/launch.c`) | Re-exec works |
| `exec -a fakename`, stdin pipe, `timeout(1)`, `bin/dk` (seccomp=unconfined) | Work: argv[0] is kept, the pipe data reaches main, and the pid is kept |
| print_usage split | Fixed: base cut `-h` off at about 2 KB with a NUL byte; new prints everything |
| --exec combined with other flags | `-x2 --exec 5`, `-v1 --exec 5` and `-n --exec 3` run execution N alone. `--exec 0` and `--exec abc` give usage. `--exec` with -g is refused |

### Throughput

Mean of 5-7 runs, base against new. Each run includes the re-exec.

| Workload | Base | New | Change |
|---|---|---|---|
| mutex loop (400k ops, -x1) | 0.246 s | 0.242 s | ~0 |
| atomic loop (1.2M ops, -x1) | 0.955 s | 0.941 s | ~0 |
| seqlock-fence -x3000 | 3.191 s | 3.163 s | ~0 |
| sem-sb -x3000 | 3.88 s | 2.77 s | -29% (pool) |
| dl-barrier -x3000 | 4.28 s | 3.14 s | -27% |
| `atomic::wait` -x3000 | 2.85 s | 2.39 s | -16% |

Execution counts are equal (3000 of 3000).

The re-exec costs about 0.4 ms per process:
- tiny program, 200 serial runs: 2.05 s, against 1.97 s with `--keep-aslr`;
- katago `version` in dk: about 1 ms more per run.

The hot-path cost of the trace hash with the flag off is one predicted branch in `take_step`. xoshiro replaces libc `random()`, which takes a lock.

### Seed placement

`reseed(seed_mix(seed, execution_number))` runs after `take_snapshot()` returns in each execution's child.
- `execution_number` lives in the ModelChecker, in model (shared) memory, and is incremented before rollback, so the reseed sees the right number.
- Executions that end by assertion, deadlock or a pruned path all go through `finish_execution` → rollback, so the next child gets n+1. The tests above confirm this.
- With `-n` the reseed also runs (it is on the same path).
- Forked native children never use the Random tester.
- The program's `srandom`/`seed48` are seeded on the same path, only when `!trust`.

The other cross-execution state in shared memory does not feed choices:
- `raceset` only deduplicates race printing;
- `checkfree` and `collect_step` are reset per execution.

### sysfutex pool (4b2ba8c): no defect found

- **Bounded:** 64 static entries, then `snapshot_calloc`. Overflow is correct and only slower.
- **Reset per execution:** `wq_table`, `pool` and `npool` are libmodel .bss. Every execution is a fresh fork of the snapshot parent, and `wq_get` cannot run before the snapshot: it needs `model`, `!GET_MODEL_FLAG` and a current thread, and `sem_*` call `createModelIfNotExist` first.
- **Forked native child:** gets a private copy of the table and pool. Before this change the queues sat in shared model memory, which the child could write.
- **A heap futex word reused across executions:** the table is empty again in the next execution.
- **Queue addresses** are now the same in every execution. This is better for -g location checks, and -g counts on the futex/semaphore tests did not change.

## Findings

### Major 1: after the re-exec the process and every model thread are named `exe`

`execve("/proc/self/exe", ...)` makes the kernel set comm to the basename of the path it was given, which is `exe`.

What this breaks:
- `prctl(PR_GET_NAME)` and `/proc/<pid>/comm`.
- `ps -o comm`, `pgrep` without `-f`, `killall`.
- Through `default_thread_name()` (sysfutex.cc:606-627, read from the main thread), the default name of every model thread, so `pthread_getname_np` returns the wrong name.
- `getauxval(AT_EXECFN)` becomes `/proc/self/exe`.

Reproducer: `rx/comm.c`.

```
$ LD_LIBRARY_PATH=<base> C11TESTER="-x1 -v1" ./comm   ->  main name=comm worker name ok=1
$ LD_LIBRARY_PATH=wt-hyb1 C11TESTER="-x1 -v1" ./comm  ->  main name=exe worker name ok=0
```

Real impact:
- **katago harness.** scripts/katago/catch_segv.sh finds its target with `ps -eo pid,pcpu,comm | awk '$3=="katago"'`. Under dk, katago now shows as `exe`: verified with `ps` in the container, where both katago processes were listed as `exe`. So `P` comes back empty and the gdb step fails.
- **Programs that branch on thread names.** The sysfutex.cc comment on prctl cites ClickHouse T5, where a wrong thread name switched allocation tracing off.

Fix:
1. In image 1, put the comm into the guard: `setenv(ASLR_GUARD, comm)`.
2. In the re-exec branch, `prctl(PR_SET_NAME, getenv(ASLR_GUARD))` before `unsetenv`. This runs before any thread exists and before `process_name` is read.

AT_EXECFN cannot be restored that way. Exec'ing `realpath(/proc/self/exe)` when the file is not deleted would fix AT_EXECFN, and comm in most cases.

### Minor 1: constructors of native libraries that initialize before libmodel run twice

`bin/cc` and run.sh put `-lmodel` before the user's libraries. A native library that does not depend on libmodel is therefore initialized first. Examples: system libraries, `C11TESTER_NATIVE` objects, `-lfoo` after `-lmodel`.

Reproducer: `rx/nlib.c` and `rx/prog.c`. Their side effects happen in both images:
- a `write(1, ...)` in the constructor prints twice;
- a file the constructor appends to gets 2 lines;
- an fd the constructor opened without O_CLOEXEC leaks: the program sees `nlib_fd=4` and one extra open fd, against 3 with `--keep-aslr`.

Unflushed stdio output from image 1 is dropped. It is not doubled, because image 2 prints it again, and that holds only when stdout is not a tty. Unbuffered stderr and tty output are doubled.

The same applies to:
- a constructor that reads stdin through stdio: the pipe data it buffered is lost;
- one that `chdir`s relatively;
- one that extends `PATH` or `LD_LIBRARY_PATH` in the environment.

LD_PRELOAD libraries were not affected: their constructor ran once, after libmodel's.

Mitigation: document it, or link `-lmodel` last in `bin/cc`. That puts libmodel earlier in the init order only for libraries that do not depend on it.

### Minor 2: the "(ASLR on: trace hashes ...)" note and the warning contain the substring `race`

The startup line is printed on every run where ASLR stays on. Grep-based checks for races then fail:
- `mutex-static-kind.cc` `EXPECT-NOT: -x100 => race` fails under `C11TESTER_KEEP_ASLR=1 test/regress/run.sh`. Reproduced: "FAIL mutex-static-kind.cc [-x100]: matches /race/".
- rerun-v2.sh's threadedfilereader loop (`grep -q 'race\|BUG'`) would count every run as failed.

This happens with `--keep-aslr`, in Docker with the default seccomp profile, and with setuid binaries. Reproduced in Docker: plain `docker run c11bench` refuses `personality(0x40000)` with EPERM, so every run prints the WARNING and the note. The in-tree `dk`/`dkm` use `seccomp=unconfined`, so they are not affected.

Fix: print the ASLR note only with `--trace-hash`, and word the warning without "trace".

### Minor 3: the re-exec breaks a program started through the dynamic loader

Under `/lib64/ld-linux-x86-64.so.2 ./prog arg1`:
- `/proc/self/exe` is ld.so;
- the constructor's argv has been shifted by ld.so (it starts at `./prog`);
- so image 2 runs `ld.so ./prog arg1` minus its first word, and gets "arg1: error while loading shared libraries".

It works with `--keep-aslr`. Reproduced in `rx/`. No in-tree harness launches this way.

Fix: take argv from `/proc/self/cmdline` when `/proc/self/exe` is not the main program, for example when `getauxval(AT_BASE)` maps the exe. The simpler fix is to always take argv from `/proc/self/cmdline`.

### Minor 4: the guard variable is visible to the program

`/proc/self/environ` of the re-executed image contains `C11TESTER_ASLR_REEXEC=1`; `prog` printed `guard in /proc/self/environ=1`. Native constructors that run before libmodel's in image 2 also see it in `getenv`. Low impact.

### Minor 5: the trace hash does not normalise pointers into argv/env strings

The window `[__libc_stack_end - 8 MB, +4 MB)` hashes an address as its offset from `__libc_stack_end`. That offset is stable for stack frames. It is not stable for the argv/env strings above `__libc_stack_end`: their distance from it depends on the argv[0] length and on the 16-byte alignment of the env size.

Reproducer `th/th.c` stores `argv[1]` and `getenv("HOME")` into atomics. Its execution-1 hash differs between:
- `./th` and the same binary by absolute path;
- runs with one extra env var;
- runs with a longer argv[1];
- the run and its `--exec 1` rerun.

Only the hash diverges. The execution itself is the same: the randomized execution choices do not depend on these values. A pointer passed as a thread argument (`th/th3.c`) is stable.

Fix: hash such addresses as an offset from `arg_start` / `env_start` (/proc/self/stat), or document it.

### Minor 6: option nits

- `--epoch` help says "MONO alone: 1000 s". The code gives MONO = 1000 s when REAL is given alone.
- `parse_u64` uses base 0: `--seed 010` is 8, and `--seed 08` is a usage error.
- `--exec` uses `atoi`: `--exec 99999999999` runs "execution 1215752191".
- `--exec` without `--seed` silently uses a clock seed, so it reruns nothing. It should warn or refuse.

### Minor 7: a new line on every run

`C11Tester: --seed 0x... --epoch ...:...` is printed on every run, in -g as well. No in-tree parser is affected:
- compare.py and the regress patterns pass;
- the lowercase hex in the seed cannot match `BUG`/`race`.

Out-of-tree output diffs will see it.

## Constraints

1. **ADDR_NO_RANDOMIZE is inherited** by every process the program starts. This is documented in main.cc. `bin/dk` does not pass `C11TESTER_KEEP_ASLR` into the container, so in dk only `--keep-aslr` in `C11TESTER` works.
2. **setuid/setgid or file-capability binaries.** The kernel clears ADDR_NO_RANDOMIZE on a elevated exec. Image 2 then prints "still on after re-executing", and early constructors run twice with permissions. There is no loop, because of the guard. This is from reasoning only: setuid cannot be tested without root.
3. **A host that dlopens an instrumented library**, so that libmodel arrives late. The constructor re-execs the whole host, which starts over (`rx/host.c`: "host start" is printed twice). The base runtime did not work in this setup either (inst_fn never returned), so it was unsupported already.
4. **A isolated environment that refuses personality, or no /proc.** There is a warning on every run, and hashes are not stable across runs. `--exec` still reproduces the choices.
5. **Changes for -g:**
   - `random()`/`drand48` are no longer clock-seeded per execution: glibc's default seed is left as it is. This is intended and documented (genmc-mode.md, random-g.c).
   - Futex/semaphore queue addresses are now stable.
   - ASLR is off.
   - No count moved on regress or the litmus corpus.

## Gate 10b

This is a re-review of 9f055e7, diffed against 274a42d. Scratch files and reproducers are in `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate10b/`. `old/` there is a build of 274a42d, used for A/B comparison.

**Verdict: no major findings.** The gate-10 findings are fixed. The new mechanisms held up for every realistic program tried. Every difference I found exists in 274a42d too, or needs an unrealistic setup.

### Results

**Regress:** `test/regress/run.sh` with the lib-next plugin gives **573 passed, 0 failed**.

**Gate-10 fixes confirmed:**
- **Minor 1:** `gate10/rx/prog` + `libnlib`: the native ctor now runs once (`ctor-count.txt` has 1 line), `nlib_fd=3`, and stdin is intact.
- **Process name:** `comm` is now the program's name, not `exe`.
- **Minor 3:** running through ld.so works.
- **Minor 4:** `getenv` of the guard is unset and `/proc/self/environ` no longer contains it.
- **Minor 5:** `th.c` gives the same hash for a relative path, an absolute path, a longer argv[1], and the `--exec 1` rerun.
- **Minor 6:** the option nits are fixed.

**initfirst:**
- On glibc 2.43, an `INITFIRST` object is initialised before the executable's `.preinit_array`. A preinit function prints `pers=40000`, and it prints only once. So no program code at all runs before the re-exec, except LD_AUDIT modules.
- libmodel's `.init_array` holds only `aslr_ctor` and `frame_dummy`. It has no C++ static constructors.
- The constructor path calls libmodel's own interposers:
  - `read`/`close`: plain fd-table lookups;
  - `memset`: byte loop while `real_memset` is unset;
  - `prctl`/`execve`: `dlsym(RTLD_NEXT)`, plus `__cxa_guard`, which libmodel exports itself;
  - `StdoutForExec`: returns early, because `model_out == 1`.

  None of these touch stdio, malloc or locale. errno/TLS is already set up by ld.so. `dlsym` works at that point.
- No library on this host has `INITFIRST`.

**Programs tried**, each with `-x` and `-g`, against both this commit and `old/`:

| Program | Result |
|---|---|
| C++ with static ctors (iostream, `std::map`/`std::string` globals, lambda-initialised vector of atomics, `std::thread`) | same as `old/` |
| same, with LD_PRELOAD of a toy bump malloc that has a ctor | same as `old/` |
| same, with LD_PRELOAD of a malloc-calling library that has a ctor | same as `old/` |
| program that `dlopen`s libm and a native lib whose ctor mallocs | same as `old/` |
| iris `test2` | same as `old/` |
| iris `test2` linked against the instrumented `libiris.so` | same as `old/` |
| cdschecker chase-lev-deque, mpmc-queue, linuxrwlocks | identical counts to `old/` |

When I first ran the preload cases, each preload ctor seemed to print twice. That was `timeout(1)` inheriting LD_PRELOAD (different pid), not a second run.

**Re-exec target:**
- Each of these gave the right argv[0] and `comm`, with ASLR off:
  - relative symlink;
  - symlink in a subdirectory;
  - absolute symlink;
  - lookup through `PATH`;
  - absolute path;
  - `ld.so ./lnk`;
  - memfd `fexecve`, both with and without CLOEXEC.
- An LD_AUDIT module that `chdir("/")` before the constructor: AT_EXECFN no longer stats, so the resolved `/proc/self/exe` path is used. Works.
- An LD_AUDIT module that renames another binary over the exe, or deletes the exe: falls back to `/proc/self/exe`, and the *old* image runs. Works.

**argv:**
- Empty strings and newlines survive, as in `env.c.exe "" $'a\nb' "" 'sp ace'`.
- argv over 1 MB (9 × 120 KB) falls back to the constructor's argv, and the run is correct.
- argv changed in preinit: not applicable, because preinit runs after the re-exec.

**Environment:**
- `environ == envp`, and the number of entries equals the `--keep-aslr` run.
- `getenv` works for variables both before and after the guard, and so do `setenv`/`unsetenv`.

### Minor A: the guard's removal leaves a double NULL, so walking past envp finds an empty auxv (pre-existing)

Image 2 shifts envp down by one, so the auxv that follows envp starts one slot after the first NULL. Code that finds auxv by walking `environ` to its NULL then sees `AT_NULL` right away.

Reproducer `env.c`:
- re-exec: `auxv-walk entries=0 pagesz=-1`;
- `--keep-aslr` or `setarch -R`: 22 entries, `pagesz=4096`.

`getauxval` is unaffected. 274a42d's `unsetenv` had the same effect, so this is **not a regression**.

Who does this: the Go runtime's `sysargs` (it falls back to `/proc/self/auxv`) and some older hand-written code. No in-tree benchmark is affected.

Fix, if wanted: leave the slot in place as a harmless entry (e.g. `C11TESTER_ASLR_REEXEC=` or a dummy `_=`) instead of shifting. Or document it.

### Minor B: the zeroed guard shows up in `/proc/self/environ` as one empty entry per byte

The comment says "an empty entry". In fact all `strlen(guard)` bytes become NUL, so a reader that splits on NUL sees ~30 trailing empty strings. `env.c` shows `proc_environ=82 (empty 32)` against 50. This affects only external readers of `/proc/PID/environ` (`ps e`, `xargs -0`). Cosmetic; fix the comment, or write the slot as a short dummy entry.

### Minor C: an environment with more than 65534 variables is silently truncated

`newenv` holds `1<<16` pointers, and entries beyond that are dropped without a word. With 70000 variables, `C11TESTER` (the last entry) was lost and the run used the default options. This is unrealistic, but it should fail safe: skip the re-exec and warn, as for an oversized cmdline.

### Minor D: hash keys of argv/env strings depend on the string's index

This is as designed: `(index, offset)`. The hash is stable when lengths change or the exe path changes. It still changes when a variable is inserted *before* the referenced one:
- `A=1 HOME=/h` ≠ `HOME=/h A=1`;
- `HOME=/h A=1 B=2` = `HOME=/h A=1`.

Worth one line in the docs.

### Minor E: option-parsing nit

`--seed 0x0x5` is accepted as 5, because `strtoull` with base 16 skips a second `0x`. Harmless.

### Constraints

1. **INITFIRST is last-mapped-wins.** On glibc older than 2.34, `libpthread.so.0` carries `DF_1_INITFIRST` and is mapped after libmodel. libmodel then silently loses first place, and gate-10 Minor 1 (double native ctors) comes back. The same happens if any LD_PRELOAD or DT_NEEDED library has INITFIRST. This host (glibc 2.43) and the Docker image (Ubuntu 26.04) are not affected.
2. **LD_AUDIT modules run before the re-exec**, twice. Their side effects (`chdir`, renames) are handled by the stat check.
3. **Pre-existing, unrelated to this commit:**
   - LD_PRELOAD of jemalloc loses the program's captured output in randomized runs, and `-g` hangs. The same happens with `old/` and with the pre-hyb1 base.
   - iris `test_lfringbuffer -x10` segfaults (rc 139) with this commit, `old/`, the pre-hyb1 base, and `--keep-aslr`. `-g -x3` times out with this commit and with `old/`.

## Triage (lead, 2026-12-10)
- Gate 10 major (comm "exe") is fixed in 9f055e7, and gate 10b confirmed it. The gate 10 minors are fixed.
- Gate 10b minors A-E are batched. C (over 65534 env vars: skip the re-exec and warn) and E (`0x0x5`) are to be fixed with the next hybrid change.
- Constraints accepted: initfirst on glibc older than 2.34; LD_AUDIT runs twice; D (env-string hash key) to be documented.
- Pre-existing failures logged as TI-16 (jemalloc preload) and TI-17 (iris lfringbuffer).
- Merged into next.
