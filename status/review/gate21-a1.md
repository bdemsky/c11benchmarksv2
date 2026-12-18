# Gate 21: agent API step A1 (thread names, function events, sym/mem)

Runtime `agent-a1` (eeee977..a3ae5c6, wt-a1) and pass `a1-pass`
(c0cc414..9edd757, wt-a1-pass, built plugin `build/libCDSPass.so`).
Everything was built and run from scratch copies in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate21/`:
`new/` is `git archive agent-a1` and `base/` is `git archive eeee977`, both built with `make`.
The reproducers are in `gate21/repro/` (`run.sh`).

**Verdict: not ready. There are 4 majors.**

1. A thread query like `t1` is silently read as thread id 1.
2. Call stacks keep a frame that longjmp left. The documented stack-pointer resync does not work.
3. `std::thread(f)` threads can be named after a stale heap word, which depends on the schedule.
4. With hooks idle, `-cds-func-events=user` costs 13–14% on call-heavy code, not the reported ≤2.7%. The agent guide recommends that build by default.

Non-session behaviour is unchanged:
- the default-mode IR is identical apart from the site calls;
- schedules and `-g` counts are identical;
- the regress suite passes under both plugins.

## What was run

| check | result |
|---|---|
| run.sh, new lib + new plugin | **858 passed, 0 failed** |
| run.sh, new lib + lib-next plugin (old) | **851 passed, 0 failed, 5 skipped** |
| run.sh, new lib + new plugin, `REGRESS_CFLAGS=-cds-func-events=user` | **858 passed, 0 failed** |
| IR after the pass, old plugin vs new (default options, `-O1 -g`), with the `cds_thread_site` calls and their strings stripped | **identical** for all 302 regress tests and all 495 compilable GenMC-corpus variants (69 need `-D` flags; same for both) |
| GenMC corpus (`tests/correct` + `tests/wrong`, every `args.rc11.mo.in` line), 4 configs: B = eeee977 + old plugin, O = new lib + old plugin, N = new lib + new plugin, U = N + `-cds-func-events=user`. For each: `-g -M genmc` counts, and 30 randomized executions with `--seed=7 --epoch` fixed, compared by the recorded scripts (`--record`; the `expect-hash` lines are left out) plus the output with addresses masked | see "Schedules and -g counts" below |
| names-stable.py (20 seeds) on my own C++ program (static-ctor thread, `emplace_back` pool, two `std::async`, recursive thread creation 3 levels deep) | identical; also identical at -O0, and with the old plugin at -O1/-O2 (`FUNC+0xOFF` sites) |
| speed, randomized execution (`-x 1000`, 5 interleaved reps), call-heavy C++ (`fib(15)` + small inlined methods, 3 threads) | B 2.54 s, N 2.53 s (O1) / 2.54 vs 2.51 (O2); **U 2.87–2.88 s (+13–14%)**, all 2.86–2.93 |
| speed, list under a mutex (user code with plain accesses, small helpers) | B 2.22, N 2.19, U 2.26 s (+1.6% vs B) |
| session explore (window, 3000 executions, recursion 2000 deep) | base 5.4–5.5 s, N build 5.4–5.6 s, U build 6.5–6.8 s (stacks kept: +20%, sessions only) |
| read-only commands perturbing a session (`threads`, `sym * all`, `mem`, `thread` inserted between steps, randomized execution, restore) | replies of the other commands identical |
| session commands in a nested fork child (after `window`/`explore`/`continue`), after `restore`, at state 0, with a thread mid-creation, during static-ctor init | all fine; names recomputed per process/execution correctly |
| exceptions caught 3 frames up, signal handler, `std::terminate` from `noexcept`, `pthread_exit` 4 frames deep, `exit`, `musttail` at -O2, `std::async`, lambdas, member pointers, functors, `std::function`, `std::jthread` | no crash; frames right (except longjmp, M2) |
| `mem`: two racing relaxed 8-byte atomics, half of an atomic, atomic array element, 1 MB array (refused, read in parts), page-crossing read, TLS (`tl`, `errno`, refused), `stdout`/`environ`/`std::cout` in libc/libstdc++, unmapped, size 0, past end | all answered sensibly (minors below) |
| `sym` on a real grpc binary (party_mpsc_test, 180 MB, 120 k symbols) | `*Party*` 0.4 s first time, 0.2 s after |
| 17 k-character mangled names (template depth 1500) and ~10 k (depth 1000) as thread callable and frame | no crash (the demangler's recursion limit returns the mangled name) |
| OpenMP | not testable: no libomp; with libgomp no thread reaches the model (not A1's) |

### Schedules and -g counts

There are 659 tests (variants × arg lines). All four configs compiled 632 of
them **identically**: the same `-g` counts and the same 30 randomized execution schedules.
The other 27 break down as follows:

- **18 buggy programs (`wrong/...`):** the hash differs, but only because the
  output backtrace names the library path and the exe (`base/libmodel.so`,
  `./B.exe`). The recorded scripts are identical. (Checked by hand on `weard/sb`.)
- **1 test** (`saver/spin-2cas10`): times out in every config.
- **2 tests: `-cds-func-events=user` changes the blocked count.** On
  `data-structures/spinlock` and `ttaslock`, U gives `4,3,1,0` where B/O/N give
  `4,4,1,0` (complete, blocked, pruned, buggy). See Constraints.
- **6 tests timed out at 30 s in one config only, under load:** buf_ring,
  lockN-r, lockN-rw, wcas-locks, lock2inc and lockinc with N=5/6. Rerun with
  150 s and `-x 3`, buf_ring, lock2inc (N=2..6), lockinc (N=2..6) and lockN-r
  (N=6), lockN-rw (N=6) and wcas-locks (N=5) are identical in all four
  configs (`720,13086,12935,0` for the N=6 ones). N=7 times out in all four.
  So all six were timing noise.

The randomized execution schedules are identical in every config, including U, so the events
do not change randomized execution schedules on this corpus. For default-mode builds the
IR is identical anyway (above).

## Majors

### M1. A thread query `t1`/`T1`/`t2` is read as an id, silently

`query_id` (threadnames.cc) takes `T` or `t` followed by digits as an id.
Litmus-style programs name their thread functions `t0`, `t1`, `t2`, `T1`,
and so on, so `thread t1` returns **main** (id 1), and `thread t2` returns the thread
running `t1`. Nothing says so: the reply is `ok` with a valid thread.
`run_until thread=t1` waits for main in the same way.
This is a wrong answer exactly where an LLM is most likely to use a function
name as the query.

Repro (`repro/run.sh`, t1.c: `pthread_create(t1)`, `pthread_create(t2)`):

    run_until at=t1.c:7
    thread t1   -> {"id":1,"name":"main",...}
    thread t2   -> {"id":2,"name":"main/t1@t1.c:10#0",...}

Fix suggestion: accept only bare digits as an id, or `T<digits>`, but then
check whether any thread's FUNC is also that word, and refuse with both
candidates if so.

### M2. longjmp leaves a stale frame on the stack for good

doc/session.md says an entry drops "the frames whose stack pointer is below
its own" and that a frame longjmp left "shows until the thread's next event".
That does not hold. The recorded `sp` is `__builtin_frame_address(0)` of
`cds_func_enter`, so it depends on each caller's prologue (pushes, locals).
Two sibling calls from the same frame record different or equal values,
and neither "below" nor "equal" means "gone". In t1.c,
`t1: if (!setjmp(jb)) f2(1); f3(2);` (f2 longjmps) gives

    thread 2 -> "stack":[{"func":"f3"},{"func":"f2"},{"func":"t1"}]

f2's frame was left by longjmp and never goes away; it stays until t1 returns.
In t1.c, f3's prologue pushes 3 registers and f2's pushes 1, so f3's recorded
sp is lower and f2 looks like its caller. With a 16-byte local in f2 the two
values are equal, and the result is the same.

I tried the obvious fix, `<=` instead of `<` in `fe_push` and `pre_event`, in
a scratch copy. It does not fix t1.c, because the value is prologue-dependent,
and it **breaks** all three stacks regress tests (`session-stacks.c`,
`session-stacks-cxx.cc`, `session-stacks-o2.c`: 0 of 3 pass): inlined callees
share their caller's physical frame, so they compare equal. A real fix needs:
- the instrumented function's own CFA (e.g. the pass passes
  `llvm.addressofreturnaddress`, or the frame address of the instrumented
  function, not the hook's), so that siblings compare equal and children strictly lower;
- and knowledge of the jump: wrap `longjmp`/`_longjmp`/`siglongjmp` to mark the
  thread, so that the next event also drops the frames at its own CFA that are
  not its inlined ancestors. Or the doc should say that longjmp'd frames may persist.

The regress test `session-stacks.c` passes only because of its particular frame sizes.

### M3. std::thread with a function pointer is named after stale heap memory, and the name depends on the schedule

`func_note_create` copies up to 6 words of the `_State` object, bounded by
`malloc_usable_size(arg)`, which includes the allocator's slack. `func_of` then
scans those words **from the last one** for any word that is the exact start
of a function. For a 16-byte `_State` (`std::thread t(fp)`, no arguments),
the usable size is 24, so word 2 is whatever the previous user of the chunk
left there. If that is a function address, the thread takes that function's name.

- `repro/stale2.cc`: main allocates and frees a 24-byte struct holding `&alpha`, then
  `std::thread t(fp)` with `fp = work`. The result is `main/alpha@stale2.cc:14#0` for a thread
  that runs `work`.
- `repro/stale4.cc`: two threads race to store `alpha`/`beta` into a struct; main frees it,
  then makes `std::thread t(fp)`. Seeds 1..6 give `beta, alpha, alpha, alpha, alpha, beta`,
  so **the name is not stable across seeds**, which breaks A1's acceptance criterion.

Fix suggestion: never read past the object. The callable is the tuple's first
element, which libstdc++ lays out last, so its position needs the object
size, which is unknown. Instead, take the first word after the vptr when the
tuple has one element, and otherwise use the arity from the demangled `_M_run` type.
Or name a function-pointer thread by its first instrumented frame or start routine once it runs.
And never prefer later words over earlier ones.

### M4. `-cds-func-events=user` with hooks idle: +13–14% on call-heavy code; the agent guide makes it the default build

The worst case the brief asked for (call-heavy C++: `fib(15)` plus small methods,
3 threads, `-x 1000`, 5 interleaved reps):

| config | O1 mean | O2 mean |
|---|---|---|
| B (eeee977, old plugin) | 2.539 s | 2.536 s |
| N (new, default `none`) | 2.529 s | 2.510 s |
| U (`user`, no session) | **2.872 s (+13%)** | **2.882 s (+14%)** |
| A (`all`) | 2.862 s | 2.934 s |

On ordinary code (a mutex-protected list with plain accesses) it is +1.6%.
The default build (`none`) is unchanged.
- A1's acceptance criterion is "speed within 3% with hooks idle", and the author's
  ≤2.7% does not hold for call-heavy code.
- doc/agent-guide.md's "Build the program" line has `-cds-func-events=user`
  for every build. An agent following it explores randomly 13% slower on such programs.
  That contradicts design principle 8 ("Randomized execution speed is untouchable") unless
  it is a separate test build.

Each idle event is a PLT call into libmodel plus a load and a compare.
Two options:
- make the idle check inline: the pass loads a hidden flag (a GOT-relative
  global exported by libmodel) and branches around the call;
- or keep the flag and change the guide to "use it for session/test builds,
  not for randomized runs", with the measured cost.

## Constraints

- **New plugin needs the new runtime.** `cds_thread_site` is emitted for every
  `-g` build. A program built with the new plugin fails to link against
  lib-next or any older libmodel (`undefined reference to cds_thread_site`).
  The plugin and runtime must be deployed together (bin/cc users, lib-next). A
  weak declaration (`extern_weak` plus a null check) would remove the ordering
  constraint at the cost of one compare per thread creation.
- **`-cds-func-events=user` changes optimisation, and so `-g` counts, on some programs.**
  On spinlock and ttaslock (GenMC corpus) the blocked count changes from 4 to 3,
  and the U build recognises one more spin loop (`cds_spin_annot` plus a second
  `cds_spin_enter/exit`): the inaccessible-memory calls change the loop shape
  after inlining. The complete counts and verdicts are the same; no other corpus program changes (Schedules and -g counts).
  The default `none` is unaffected (identical IR). This is expected from inserting
  calls at PipelineStart, but saved results and expectations from a U build are
  not comparable with a normal build's. Say so in the doc.
- **Names depend on who creates a thread.** A thread made by whichever thread
  wins a race (a lazily grown pool, a CAS-elected creator) gets a different
  parent prefix in different executions (racy.c: `leaf2` under `mid#0`/`#1`/`#2`).
  This is by design, but the doc's "the names are the same in every execution
  and with every seed" is only true for creation that is deterministic per creator.
  Say so.
- **Licence: fine.** The repo's LICENSE is GPLv2, and the runtime prints "Distributed under the GPLv2".
  - cp-demangle.c/.h and libiberty.h are GPLv2-or-later; cp-demangle has the libiberty linking exception.
  - ansidecl.h is GPLv2+, and demangle.h is LGPLv2+ with an exception.
  - All of these are compatible with GPLv2. A future relicensing to a permissive licence would have to replace them.
- **libc++** was not tested (not installed). There, `sym_in_libstdcxx` is never true, so
  every std::thread's FUNC will be the instantiated `std::__thread_proxy`. That is
  stable but not informative.
- **Sessions with an events build** run window exploration about 20% slower on
  deep recursion (stacks kept). This affects sessions only.

## Minors (one line each)

1. `run_until thread=NAME` with a name no thread will ever have runs a whole execution before the hint, and `thread=T9` (an id that never exists) gives no hint at all.
2. `thread #1` is impossible: `#` starts a comment, so a `#K`-only query (documented as valid) gives the usage error.
3. `thread /` resolves to main; an empty anchored pattern should be an error.
4. The Python `Thread` passes its full name unanchored. A full name is not unique as a suffix pattern when a FUNC ends in `::main` (`App::main`), so anchor it (`'/' + name`).
5. `mem SYM+OFF:SIZE` that covers only part of an atomic location drops the `atomic` info and shows raw bytes. It is inconsistent with `mem SYM` when the latest value is not yet in memory.
6. Numbers past 2^63 (`mem 0xffffffffffffffff:8`) are reported as "no symbol '0xff..'" instead of a parse or range error.
7. Long demangled names: `sym`'s `name` is the truncated or undemangled mangled string (1024-byte buffer) while `mangled` is the same; say "truncated".
8. Stack frames with names over the demangler limit appear as 17 KB mangled strings in `threads`; cap them.
9. `func_note_create` names, the `FUNC+0xOFF` unwinder and stacks are session-only (`fe_state==1`), as intended. But if the 256 MB mapping fails, names silently degrade to `thread`; add it to the reply's `stacks` note.
10. symbols.cc's fortified `memcpy` becomes `__memcpy_chk` (glibc), which skips the WRAPPED list. It is harmless (glibc's own), but inconsistent with the file's claim.
11. User mode without `-g`: no `DISubprogram`, so every function (std::atomic's inline members too) gets events. Doc: `-g` is required for `=user` to mean "user".
12. `isSystemFile` is `/usr/` only. A program built under `/usr/src` gets no sites or user events, and header-only libraries in `/usr/local/include` count as system.
13. The `pre[]` and `fe_pop` lost-frame counters pop without matching the descriptor; this only matters past 256 MB or 256 pre-model frames.
14. Name depth over 64 segments: `split` truncates, so suffix matching compares the wrong segments. A name over 1000 characters (about 15 levels) cannot be queried in full (`thread_query_ok`).
15. Clang local lambdas are `main::$_N`, numbered over the whole function. Adding a lambda anywhere in `main` renames the others' threads. That is stable across schedules but not across edits; the doc says `main::$_0`, fine, but warn.
16. `std::function` and virtual member-function threads get FUNC `thread`.
17. `__clang_call_terminate` appears as a user frame (it has no DISubprogram).
18. `threads` gives `parent` as an id and `thread` gives it as `{id,name}`. Stacks are strings in `threads`/`state` and `{func,def}` objects in `thread`. Pick one shape each.
19. `at:"-"` for start, `pthread_create` and `pthread_join` (no memory position) even when the stack shows where the thread is. Use the top frame's function, or the call's position.
20. The pass's `createsThread` prefix `_ZNSt6threadC1` also matches the default and move constructors. At -O0 a `std::thread b(std::move(a))` gets a `cds_thread_site` call (checked: before `_ZNSt6threadC2EOS_`) and so sets a stale site that a later uninstrumented creation (a function-pointer `pthread_create`) inherits (documented in general, but this case is avoidable: match the templated constructor `C1I`/`C2I` only).

## LLM-usability critique

What would confuse an agent:

- **Id vs name ambiguity** (M1) is the worst: an agent names threads by their function first.
  `t1` must never silently mean id 1.
- **Two shapes for the same thing** (minor 18): an agent that parses `threads[].stack`
  as strings breaks on `thread.stack`, and `parent` is an int in one reply and an object in the other.
- **Name noise.** `main/std::__future_base::_Async_state_impl::_M_run@ex.cc:21#0` for every
  `std::async`, and `main::$_3` for lambdas. The site carries the information, but
  the FUNC part is unhelpful and unstable across edits. Suggest naming std::async
  threads `async` and clang lambdas `lambda@LINE` (or `lambdaN` as for GCC).
- **Errors are good.** Ambiguous and unknown queries list the candidates with id and name,
  and say what to add. `mem` errors say how to read past the end or in parts. `stacks:"off:
  build with ..."` tells the agent how to get them. Keep this style.
- **`run_until thread=` typos** cost a whole execution (minor 1). Validate the pattern's shape
  up front, and if no current thread matches even FUNC or SITE, say "no thread
  has this name yet; waiting for one made later" in the reply rather than
  after the run.
- **`at` vs `next`**: `next` shows the raw inlining chain (`atomic_base.h:477:2 @[ ex.cc:13:44 ]`)
  while `at` shows `ex.cc:13`. That is fine, but document that `at=` in `run_until` matches any
  position in the chain, so an agent can copy either.
- **`mem` values** are unsigned decimal plus `signed` when negative. Floats and pointers to
  symbols are not decoded. A `"points_to":"sym+off"` for 8-byte values in a module would
  help an agent walk data structures.
- **"settled":false** with `latest_candidates` is clear. Say in the reply which writes
  are the candidates (ids/labels), so the agent can steer.
