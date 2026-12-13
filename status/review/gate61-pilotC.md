# Gate 61: pilot-c (4ee8d48 on next e661f95), C++ focus

Verdict: **1 major. Fix it before merging.**

## Runs
- run.sh in full (lib-next plugin): 1899 passed, 1 failed. The failure was stop-run-grace [-g --time-limit=1] ("ran past the 10s grace"), with fork-replay running at the same time.
- preload-allocator-reuse and stop-run-grace ran 6 times each on both next and pilot-c, with run.sh and fork-replay running alongside (load about 3.4). All passed on both. So the failure is a timing flake that does not reproduce on demand; the branch does not touch --time-limit.
- fork-replay.sh: 58 passed, 0 failed. persist.py with TMPDIR=/tmp/claude-1000/g61p: ok, test_pilot_c included.

## Major

**M1. --conflicts hangs forever in resolve_funcs when llvm-symbolizer's output is larger than about 128 KiB.**
- Cause: `sym_inline_funcs` runs with `--functions=linkage --inlining` and up to 64 addresses per run. That prints a mangled name for every inline frame.
- `sym_body` stops reading once the 64 KiB `sym_buf` is full, then calls `wait4` while the pipe is still open.
- The child blocks writing to the full pipe (64 KiB), and the parent waits for it forever.
- The read-then-wait pattern already existed in `symbolize_module`, but its `--functions=none` output is small. The new output scales with name length times inline depth, which is realistic for brpc/RocksDB templates.
- It happens at the end of the run (`conflicts_finish`) and in the session's conflicts/suggest commands. There is no timeout.
- Repro: 80 atomic sites, each inlined through 8 `always_inline` functions with names about 210 characters long, two threads (a generator like `deep.cc` below). Built with `-O1 -g -fpass-plugin=lib-next/libCDSPass.so`, run with `C11TESTER="-x2 --conflicts=map.txt"` under `timeout -s KILL 60`:
  - next: the map is written and the run exits 0.
  - pilot-c: both executions finish, then it hangs until the timeout kills it.
  - The same program with 1-character names (same depth) completes on pilot-c, so the trigger is output size.
- Fix:
  - Keep draining the pipe, or close `fds[0]`, before `wait4`, so the child gets EPIPE.
  - Either way, cap the output and treat truncated entries as "" (the `func_of` fallback).
  - Consider fewer addresses per run for `--functions=linkage`.
  - A wall-clock bound (kill the child) would also cover a symbolizer that stalls.
- Generator (python): for i in 0..79, define `Lvl0_<200 x>_s{i}(){__atomic_fetch_add(&v[i],1,__ATOMIC_RELAXED);}`, then `Lvl{j}_<200 x>_s{i}(){Lvl{j-1}...();}` for j=1..7. The thread function calls every `Lvl7_..._s{i}()`; main creates two such threads.

## Checked, no major
- **site_pc flag.**
  - Every reader goes through `get_site_pc`, which masks the flag out: scene.cc at=, atom_key, and threadnames uses Thread::site_pc, which is a different field. `get_code_pc` is read only by conflicts.cc.
  - site_pc is not in the trace hash or the scripts; fork-replay and conflicts-bytes replay pass.
  - With --conflicts off, `func_site_own_on` is false, so behaviour is the same as next (`(k&3)==2` matches the old `==2`).
  - With it on, every program atomic now walks the frames once (usually found at frame 0), and the `ra_kind` cache is shared.
- **Symbolizer process.**
  - It is forked from the process that calls conflicts_finish or the conflicts command, on a private stack. The new mmap fallback is used when there is no arena.
  - The child gets `PATH` only and stderr goes to /dev/null. `pipe2` uses O_CLOEXEC; wait4 targets the exact pid and returns ECHILD if a SIGCHLD reaper got there first, so it does not hang on that.
  - If the symbolizer is missing, `symbolizer_path` returns NULL, the result is "", and `func_of` is used instead.
  - Apart from M1, this is the same mechanism next already uses for traces.
- **Stack-function recording (note_frames).**
  - Runs only on a fresh cross-thread edge with function events.
  - Stores `cds_func_desc*` (the program's static data, stable across forked executions) into the store.
  - Never written to the map file, so there are no stale pointers across runs. First-edge order decides which frames are kept, which is fine for naming.
- **Cancel of run_until.**
  - `until_more_tries` stops exactly as if the tries had run out, through the same `scene_fail_reply`/`until_reply`/new_state paths, and `S->cancelled` is always cleared there.
  - `p->cancel` and `kind` are reset when a job starts, so a later run_until or scene starts clean.
- **window threads=/end= repeats.** Each copy takes the next untaken preferred (held) thread, in id order, and threads= and end= use the same order. When xq==yq is `in:F`, xf==yf, so an x/y swap does not matter.
- `finPruneWhy`: every `prune()` argument is a literal. `stallWhy` uses `heap_copy`, as `g.desc` does, and SWindow is value-initialised.

## Minors
- m1: `resolve_query` with repeats but no held threads: `threads=in:F,in:F` where in:F matches exactly 2 threads fails on the first copy (nfree=2), although the mapping is unambiguous.
- m2: `thread_query` switches to `in:FUNC` for any name containing '#' (for example `writer#2`). in:F can match more threads than the exact name did, so it may become ambiguous in a window.
- m3: cancel during a run_until with tries=1, or during step, replies "cancelling": true but nothing is cancelled and the reply carries no "cancelled".
- m4: own_key's `canon(k2)` creates the address-keyed site and leaves the line-less "?" site (created by canon(key) first) without accesses.
- m5: with --conflicts on, `ra_kind` calls `sym_line` for every new program return address, although the own path needs only the module (a small cost).
- m6: winRefused stays set across restore and other cursor moves until the next successful window, so a bare explore after a restore is refused (documented in the error text).
