# Gate 39: TI-33 (symbol tables without the model heap)

Diff reviewed: wt-ti33, branch ti33-symtab, commit 6fbad4c, `git diff 9526322..ti33-symtab`
(symbols.cc, symbols.h, model.cc, trust.h, test/regress/big-symtab.cc).
The build in wt-ti33 was checked as current: libmodel.so is newer than every source file.
Plugin: lib-next/libCDSPass.so. Logs and scripts: /home/bdemsky/mc/benchmarks/logs/gate39/.

**Verdict: one major. It is a one-line fix and should land before the merge. Everything else is a minor or a constraint.**

## Test results

| suite | result |
|---|---|
| run.sh, full (4 shards) | 1393 passed, 0 failed (380+309+354+350), as the author reported |
| fork-replay.sh | 43 passed, 0 failed |
| window-scripts.sh | 9 passed, 0 failed |
| scene-store.py | ok |
| store-verdicts.py | ok |
| run.sh session-*.c* and fork-replay.sh, with a 26 MB-.strtab library LD_PRELOADed (the mapped-name path inside sessions, kept states, restores and probes) | 120 passed, 0 failed; fork-replay 43 passed, 0 failed |
| trace-hash and fixed-seed outputs, lib-next vs the new build (randomized execution `--seed 5 --trace-hash -x8 -v1` and `-g --trace-hash -x30`) on regress programs | 148 program×mode pairs (70 C++ and 1 in 6 of the C programs, excluding SHLIB, SESSION, CFLAGS and REQUIRES-PASS tests): 142 identical. fd-fork-child-sync.cc differs only in its children's PIDs and stderr order. script-checks.c and script-replay.c differ in trace hashes, but lib-next run twice also differs from itself on them (they fork and exec timed children). So no difference is caused by the diff. |
| a program whose own .strtab is 26 MB (400k symbols, threads, mmaps, mallocs, a race on a static, a libstdc++ wait), randomized execution `-x5`/`-x20 --conflicts` and `-g -x50`, lib-next vs new | identical: program addresses, trace hashes, and the conflicts JSON byte for byte (including `func` and thread names) |

The libmodel.so `nm -D --undefined-only` list is the same as lib-next's. No new mem*/str* imports, so the rule holds.

## Major

### M1. A module whose sections run past end-of-file causes SIGBUS at startup, before execution 1, with any options

`map_sec` mmaps a file range without checking it against the file's size. The old code used `read_at` (pread), where a short read failed cleanly. The new code touches every mapped page. Now `read_tabs` (section headers), `load_table` and `wait_pool_scan` (.symtab/.strtab) all go through `map_sec`. A page wholly past EOF raises SIGBUS.

`sym_prepare` is unconditional: it runs even with `--no-libstdcxx-wait-fence` and for C programs. It also calls `read_tabs` on every module, system ones included. So one tail-truncated module kills the run. The dynamic loader needs only the PT_LOAD segments, which come first in the file, so such a library loads and runs natively.

The same SIGBUS happens later if a module file is truncated or rewritten in place during the run. This applies to the persistent .strtab mapping, and to the temporary maps during a lazy load in an execution.

Reproducer (scratchpad/gate39/trlib.cc and trmain.cc):
```
clang++-21 -O1 -shared -fPIC trlib.cc -o libtrlib.so        # 10k symbols: .symtab past the LOAD segments
truncate -s 12296 libtrlib.so                               # cut after the last PT_LOAD
clang++-21 -std=c++20 -O1 -g -fpass-plugin=$P trmain.cc -o trmain -L. -ltrlib -L lib-next -lmodel -lpthread
LD_LIBRARY_PATH=lib-next:. C11TESTER=-x2 ./trmain   -> 2 executions, bug-free
LD_LIBRARY_PATH=wt-ti33:. C11TESTER=-x2 ./trmain    -> "Bus error ... sym_prepare()+0x9b ... startChecker", rc 135
                                                       (the same with --no-libstdcxx-wait-fence)
```
Fix: in `map_sec`, `fstat` the fd and refuse `off + size > st_size`, and check for overflow. `sym_prepare` would then also refuse to map a .strtab that the file does not hold. The persistent mapping's later-truncation case can stay a constraint, since the program's own text faults in that case too.

## Minors

- Symbol names depend on how much heap is free (the half and quarter thresholds). For one binary, names now differ between modes, because the heap is 200 MB for randomized execution, 1 GB for -g or a window, and 2 GB for a session (or a quarter of ulimit -v). They also depend on run history, because the table loads lazily in whichever execution first needs a name.
  - Repro: a library with 3.5M symbols (scratchpad/gate39/huge.cc, `.irp a` 0..34, preloaded into hugemain.cc). `-x1 -v1` prints "note: the symbol table of libhuge.so would take 107 MB ... only .dynsym" and "memory at 00007FFFF7FB57EC". `-g -x1 -v1` prints "memory at big_cell (00007FFFF7FB57EC)". lib-next dies with an out-of-memory error.
  - Only tables needing more than about 95 MB of heap (about 3M or more symbols) are affected, and those crashed before this diff. ArangoDB needs about 30 MB (970k symbols x 32 bytes), so it is outside this window in every mode.
  - It is therefore not a regression for any binary that worked before, and a note announces it. But it does make race and conflict identities differ between randomized runs and sessions for such binaries, which F's store re-anchoring relies on.
  - Suggested follow-up: take the decision once, before the snapshot, from the binary alone. One way: put the SymEnt array in its own shared anonymous mapping made in `sym_prepare` (sized by a count-only pass), as the .strtab already is. The heap would then play no part.
- Load timing changed for C++ programs. Before, every non-system module's table loaded before the snapshot (inside the wait-pool lookup). Now it loads lazily in an execution's process. Three consequences:
  - `rec_room` and randomized execution-time heap headroom shift slightly.
  - The first naming costs real time inside an execution (randomized execution's real-clock timed waits).
  - A session probe killed at its 2 s bound while loading leaves `m->loaded = true` with a partial, unsorted table in the shared heap, and every later lookup silently uses it. The hazard existed already for C programs; this diff extends it to C++ programs, whose tables are bigger. Suggested fix: set `loaded` at the end of `load_module`, or load the non-system tables in `sym_prepare`, which is now cheap.
- When `dems_ok` is false, every `sym_lookup` demangles every symbol of the module. ArangoDB would need about 1M demangles per lookup in a 200 MB randomized execution heap, which is slow but correct. That fallback demangles into a 1024-byte buffer, whereas the cache used 4096 bytes, so names longer than 1 KB can match differently between the two paths.
- The `dems` PVec grows by doubling under a budget of room/4, so the last realloc can briefly need about 3/4 of the room in one contiguous block.
- The persistent mapping is visible in /proc/self/maps as an `r--p` mapping of the program's own file at 0x500000000000, below the PIE. Code that finds its load base by scanning maps for its own path could pick it up; most such code looks for offset 0 or r-xp, and this mapping has neither.
- A module that is dlclosed and reopened (gone, then a new SymModule) keeps its old strmap mapped: a small leak of address space.
- `sym_prepare` opens and maps the section headers of every module, system libraries included, at every startup. The cost is small; the wait-pool scan skips system modules, and this could too, except for a non-system check if wanted.
- big-symtab.cc builds a 1.5M-symbol library in run.sh, which takes about 10 s of compile time.

## Constraints (no action needed; document them)

- The fixed-address mapping at 0x500000000000 (MAP_FIXED_NOREPLACE) is only made when a .strtab is 8 MB or more.
  - It is far from the trace-hash zones: the lib zone is 256 MB below ld.so near 0x7fff..., the model zone is 1 GB below that, and the thread region is near the TP. It is also below the PIE and brk at 0x5555... with ASLR off, and below a randomized PIE.
  - It is about 16 TB below the large model heap at 0x600000000000.
  - The top-down mmap allocator, and the legacy bottom-up one from 0x2aaa..., never reach it, so the program's mmap placement does not change. This was verified: the 26 MB-.strtab program's main and thread mmap, malloc and stack addresses, and its trace hashes, were identical between lib-next and new, in both randomized execution and -g.
  - The mapping is made before the snapshot, read-only and MAP_PRIVATE, so every forked execution, kept state, probe and restore inherits it. The only pointer into it held in model state is `SymModule::strmap` (in the shared heap), and that is valid in every descendant. Nothing is allocated from it.
- A program that maps at 0x500000000000 itself would conflict:
  - with MAP_FIXED_NOREPLACE, the program's mapping now fails where it succeeded natively;
  - with MAP_FIXED, it clobbers the names (garbage names, or SIGSEGV if the program unmaps them).
  
  This is the same exposure as the model heap at 0x600000000000. If the address is already taken when `sym_prepare` runs, the names are copied instead, and a big table may then fall back to .dynsym.
- Tables in modules dlopen'd after the snapshot are never mapped. Large ones are copied if they fit; otherwise only .dynsym is used, and a note says so.
- The persistent mapping costs address space under ulimit -v (209 MB for ArangoDB) and page cache as names are touched. The page cache is clean and reclaimable, and it counts toward the cgroup.
- ELF edge cases are handled:
  - no section headers, or e_shnum 0 or SHN_XINDEX: no names;
  - stripped (.dynsym only): handled;
  - .symtab and .dynsym sharing a .strtab: the off/size match picks the mapping or not consistently;
  - a .strtab not ending in NUL: `sym_kind` and `name_is` are bounded, and an unterminated last name is dropped. The old code kept it by appending a NUL, a difference that does not matter.
- The wait-pool scan finds the same ranges as the old .symtab scan: .dynsym first, with UNDEF entries skipped, falling back to .symtab, deduplicated by address.
