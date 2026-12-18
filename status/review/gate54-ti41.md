# Gate 54: TI-41 / TI-42 (branch ti41, `git diff 9ea6695..ti41`)

Reviewed 65b29e5 (compare.py), ffbd064 (barrier re-init), 5cd0e43 (-g
uninitialized heap reads, aligned_alloc), bc0f893 (docs).  Built libmodel
in wt-ti41 is current (`make -q` clean); the baseline is wt-next (9ea6695).
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate54/
(test programs in t/).

**Verdict: no false bug report found. One major (moderate): the -g-only
fill breaks the replay of -g scripts under randomized execution.  Mergeable once it is
fixed, or once the lead downgrades it to a documented constraint.**

## Suite runs (CDSPASS=lib-next/libCDSPass.so, ulimit -v 8000000)

- test/regress/run.sh (full): **1770 passed, 0 failed** (the author's count).
- test/hybrid/fork-replay.sh: **56 passed, 0 failed**.
- test/trust/window-scripts.sh: **53 passed, 0 failed**.
- Extra base-vs-ti41 comparison: `-g -v1 -M genmc` and `-g -G -M genmc`
  (60 s each) on the 40 GenMC corpus variants in directories that use
  malloc/calloc/realloc and are not in the author's logs/ti41/list, plus 9
  regress tests that use malloc/new and are not in that list (gc.sh,
  gc.out.0* in scratch).  Of 93 comparisons:
  - 68 SAME.
  - 8 DIFF, all GenMC `wrong/memory` tests that now report the new
    uninit read: uninit-multi-writer-nohb 0/1 under -g and -G, and
    read-from-null 0/1 and read-from-null2 0/1 under -G.
  - 12 EMPTY: single-threaded programs or timeouts on both builds.
  - 5 NOBUILD: they need args-file -D flags.

  No `correct/` result changed.

## Majors

### M1 (moderate): a -g script whose execution depends on never-written heap bytes no longer replays under randomized execution

The 0xa5 fill exists only when `params->trust` is set, so a randomized execution run
that replays a `mode genmc` script (a supported cross-mode path, see
doc/scripts.md: "randomized execution that follows a -g script") reads different plain
values from the -g recording.  The script then diverges and the run exits
with status 3 ("script failed").  On 9ea6695 both modes read the same
(snapshot-deterministic) malloc leftovers, and the same script replays.
Two cases:

1. Any program whose control flow reads a never-written malloc'd field
   (a flags word the code assumes malloc zeroed, padding hashed or
   compared, and so on):

   ```c
   /* t/c7.c */
   struct S { int flags; atomic_int c; };
   atomic_int x;
   static void *t(void *a) { atomic_store(&x, 1); return 0; }
   int main() {
       pthread_t th; pthread_create(&th, 0, t, 0);
       struct S *s = malloc(sizeof(*s));
       atomic_init(&s->c, 0);
       if (s->flags & 1) (void)atomic_load(&x);   /* 0xa5 in -g, 0 in randomized execution */
       pthread_join(th, 0);
   }
   ```
   `C11TESTER="-g --record=c7.%d.scr"` explores 2 executions (base: 1).
   `C11TESTER="--replay=c7.1.scr"` prints "diverged at step 3 ... thread 1
   is not runnable" and "script failed".  On wt-next the same steps give
   "trace hash matches ... script execution: ok".

2. Every script of a new uninitialized-read bug.  For uninit-heap-read.c,
   `-g --record` writes uhr.2.scr with `rf=plain:0xa5a5a5a5` and
   `expect-bug Read of uninitialized memory`.  Under -g it replays
   (hash matches, buggy).  Without -g it gives "diverged at step 12 ... no
   plain store of that value is a candidate (candidates: plain:0 2.3=1)",
   then "script failed" with outcome complete.  So a bug that -g finds
   cannot be handed to randomized execution, which is the handoff the hybrid design
   depends on.

The doc (genmc-mode.md §5.4, "Side effect") mentions the changed plain
values, but not the replay breakage.  Suggested fix: fill whenever the run
replays a `mode genmc` script, by calling `model_uninit_startup` when
`replay_script->genmc` and gating `uninit_on` on that rather than on
`trust_mode()`.  The randomized execution replay should then also mark or report the
uninit write, so that `expect-bug` holds.  Otherwise, record the fill in
the script (a `requires`/directive) and refuse or warn on a randomized execution replay.
A cheaper alternative is to document it as a constraint in doc/scripts.md.
The reverse direction (a random script replayed under -g) already diverges
on base for this program, so it is not a regression.

## Investigated, no false report (requested checks)

Every program below ran under `-g` and `-x`, and none printed "Read of
uninitialized memory" (and none was buggy unless noted):
- **C (t/c1.c, at -O0/-O1/-O2, with the system stdatomic.h and with the
  GenMC shim):**
  - an atomic field initialized by a plain store in another thread, then
    read after an acquire;
  - atomic_init in a malloc'd struct;
  - atomic stores of the fill value itself (`(char)0xa5`, `0xa5a5a5a5`);
  - an 8-byte atomic store read back as its upper 4 bytes;
  - mutex (plain and recursive), cond, sem, spinlock, rwlock (init and
    INITIALIZER), pthread_once and trylock, all in malloc'd memory.
- **t/c2.c:**
  - explicit_bzero, strcpy, a struct copy, memmove and fread into malloc'd
    blocks;
  - a 300 KB memset block;
  - a 2 MB unwritten block (above the 1 MB limit, so not noted).
- **t/e.c (O0/O1/O2):** memset(0xa5) and memcpy of a 0xa5 table by the
  program, with constant and with variable sizes, a plain store of
  0xa5a5..., and atomic stores of it.  The race shadow catches all of
  them.
- **C++ (t/d.cc, T=1..10, at O0/O1/O2 for 1, 2 and 8).** -g counts equal
  wt-next's in every case:
  - make_shared with copies across threads, shared_ptr(new) and weak_ptr;
  - placement new (array and scalar) into malloc'd memory;
  - vector<atomic> growth and reassignment, vector<unique_ptr<atomic>>,
    `new atomic[16]()`, deque, map;
  - mutex, condition_variable and shared_mutex in a `new`'d struct;
  - promise/future, latch, std::barrier, counting and binary semaphores,
    atomic wait/notify, call_once, std::async, std::function, and
    `atomic<shared_ptr>`.
- **C++17 (t/c4.cc):** ATOMIC_VAR_INIT, std::atomic_init on malloc'd
  memory, and a constructor that initializes the field.
- **Windows (--window 3/10, --window-end):** c1, c2, uhr, d1 and d8 never
  report, because the fill is gated on params->trust.  The prefix and the
  window read the same unfilled memory, so the adopted prefix stays
  consistent.  A window misses the -g-only bug, which is documented.
- **Session restore:** sessions cannot be combined with -g, and all
  uninit/barrier state is in snapshot memory (SnapVector, and HashTable
  with snapshot_malloc).  fork-replay.sh passes 56/0.
- **-m:** rejected with -g (main.cc), so collection cannot free an
  initializing write in -g.
- **Barrier re-init (t/b.c, T=1,3,4,5,6, under -g and -x20):**
  - a struct barrier freed by another thread without a destroy, then two
    workers' barriers at recycled addresses;
  - mmap and munmap, then a worker's re-init at the same address;
  - TLS barriers in main and in two workers;
  - a free through a function pointer;
  - phased init and destroy by main, a worker's init after the destroy,
    and main's init after that worker ended.

  None was reported.  libstdc++'s std::barrier and std::latch do not use
  pthread_barrier (they are atomics plus atomic wait), and d5/d6 have
  unchanged counts.
- **compare.py `^Error: `:** GenMC's own internal and usage errors print
  `ERROR: ` (Support/Verbosity.hpp, the ERROR macro), which the
  case-sensitive regex does not match.  `Error: <kind>!` comes only from
  GenMCDriver::printErrorDetails for hard VerificationErrors.

## Minors (one line each)

- m1 compare.py OK-O0 accepts any -O0 bug (`c0['buggy'] > 0`).  It should
  require a race in the -O0 output, and ideally that the -O1 build lacks
  the racy access.  Otherwise a real -O1 -g race miss whose -O0 build
  reports something is hidden as OK-O0.
- m2 compare.py counts GenMC's `Error: Annotation error`, `Error: Mixed-size
  accesses` and `Error: System error` as program bugs.  Annotation errors
  are GenMC-side, and any GenMC error matches any C11Tester bug kind.
  Consider naming the kinds or comparing them.
- m3 An invisible write of exactly 0xa5 bytes is reported as
  uninitialized: a precompiled library storing 0xa5a5a5a5, or a 1-byte
  atomic over getrandom/read() data that happens to be 0xa5.  Reproducer:
  t/c5.c with lib5.so.  It is contrived; add it to the §5.4 caveats.
- m4 `free()` now calls `malloc_usable_size(p)` on every free, even with
  no barrier recorded, because the argument is evaluated before the
  early-out.  Check `barrier_recs` non-empty first (perf).
- m5 -g memsets every noted malloc block up to 1 MB with 0xa5 on each
  execution.  A program that allocates many 100 KB–1 MB blocks pays this
  per malloc (perf, log it).
- m6 `uninit_block` returns 0 when the first small block found below `loc`
  does not cover it, without checking `uninit_bigs`.  A location in a big
  block within 4 KB above a live small block is missed (a false negative
  only).
- m7 Blocks freed by glibc-internal paths (`reallocarray`, which calls
  `__libc_realloc` internally) leave stale `uninit_small` entries.  This is
  only a false-negative or genuine-uninit risk, since the byte check
  guards it; noted for completeness.
- m8 aligned_alloc reports even when called from uninstrumented code (a
  library's own invalid call, on a glibc that already returns EINVAL).
  It is harmless on glibc 2.43 here.

## Constraints (documented or by design)

- The uninitialized-read check is -g only: no randomized execution, windows or
  sessions.  A window over the whole program therefore differs from plain
  -g on a program that reads never-written heap (in counts and in the
  bug).
- Plain reads of never-written noted bytes see 0xa5 under -g (documented,
  §5.4).  M1 covers the replay consequence.  Natively large mallocs are
  zero (mmap'd), and the C11Tester heap already does not guarantee that
  (wt-next and ti41 both crash on t/c6.c, which assumes zeros).
