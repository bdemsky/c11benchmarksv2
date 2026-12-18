# Item 38: catboost TLockFreeQueue::Dequeue segfault (standalone repro, no eval/ files needed to read)

Binary: `src/catboost/build-c11/c11-chunk_queue-bench` (the standalone pre-eval build, Dec 9; catboost ad1bcdcf + local benchmark edits).
libmodel: c11tester codexfix 1aa3882 (the frozen tool). The default RUNPATH points at lib-next, which is too old
(no --record-findings); any codexfix build of libmodel.so should do, via LD_LIBRARY_PATH.

## Randomized execution (reproduces: seed 11 crashes at execution 626 of 1000; seed 13 is clean on this binary)
    export TMPDIR=<short dir>; ulimit -v 8000000
    LD_LIBRARY_PATH=<codexfix libmodel dir> \
    C11TESTER="-x1000 -s 11 --record-findings=$PWD/s11.case%d.scr --result-file=$PWD/s11.json" \
    timeout -s KILL 600 src/catboost/build-c11/c11-chunk_queue-bench \
      '--benchmark_filter=^BM_LF_TLockFreeQueue/2/2/8/' --benchmark_min_time=1x
(2 producers, 2 consumers, 8 items. The eval build of the unmodified source crashed at seeds 11 and 13, execution 297.)

## Replay of the witness (lfq-mpmc.s11.case626.scr)
    LD_LIBRARY_PATH=<same> C11TESTER="--replay $PWD/status/review/item38/lfq-mpmc.s11.case626.scr" \
      src/catboost/build-c11/c11-chunk_queue-bench '--benchmark_filter=^BM_LF_TLockFreeQueue/2/2/8/' --benchmark_min_time=1x
Segfaults 2/2 (exit 3), but it says "script ... not followed to its end; trace hash not checked", and the hash
differs between the two replays (477934c7..., 924d007d...). So the crash replays but the trace isn't exact:
the replay doesn't stay on the script. That may be a separate replay-fidelity bug worth checking.

## Crash site
Fault inside `cds_atomic_load64` called from `TLockFreeQueue<int>::Dequeue` +0x105 =
`util/thread/lfqueue.h:286`: `newRoot->PopQueue.store(tail->Next.load(acquire), ...)`, i.e. loading
`tail->Next` where `tail = curRoot->PopQueue.load()`. Shape: use after free of `tail` (or of `curRoot`)
reclaimed by the other consumer's `AsyncUnref`. The eval build crashed at +0x240 of the same function (other inlined site).
Backtrace: crash-excerpt.txt.

## Question
Is this a real reclamation bug in catboost's AsyncRef/AsyncUnref scheme under C++20 (a weak-memory
execution native hardware rarely shows), or a tool artifact (e.g. libmodel's free/reuse policy, a missed
synchronization, or a replay/restore issue)? Check whether the free happens before the load in the
execution's happens-before order, and what memory order the reference counting uses.

## Conclusion (Claude, 2026-12-18): a real C++20 bug in catboost's TLockFreeQueue reclamation, not a tool artifact

**Minimal reproducer:** `lfq-mini.cc` (TLockFreeQueue copied verbatim from util/thread/lfqueue.h; 2 producers x 8, 2 consumers):

    clang++-21 -std=c++20 -O1 -g -fpass-plugin=<llvm21 ce78e0c libCDSPass.so> lfq-mini.cc -o lfq-mini -L<libmodel> -lmodel -lpthread
    C11TESTER='-x5000 -s 1' ./lfq-mini

| variant | seeds 1-9, 5000 executions each | 
|---|---|
| verbatim | 18 segfaults in 45,000 executions (every seed crashes) |
| `-DSC_ROOT` equivalent: the 5 `JobQueue.load(acquire)` made `seq_cst` | 0 in 45,000 |

(libmodel: codex-file-proxy f27b0ae, i.e. with keep-helpers.) `-g` does not terminate on it (the consumers spin unboundedly).

**Mechanism.** Retired roots go on `FreePtr`, and `TryToFreeAsyncMemory` frees the list when it sees
`FreememCounter.load() == 1` (only itself in flight). A dequeuer R does `++FreememCounter` (seq_cst) and then
`JobQueue.load(acquire)`. Let A be the thread that CASed JobQueue away from root X and pushed X on `FreePtr`,
and C the thread that pops `FreePtr` (acquire, so A's CAS happens-before C) and reads the counter as 1, so C's
load precedes R's increment in the SC order S. Nothing makes A's CAS happen before R's JobQueue load: C's load
releases nothing, and R's load is acquire, not seq_cst, so the S order does not constrain it. R may read the stale
root X, which C is deleting: `curRoot->PopQueue.load()` (lfqueue.h:278) reads freed memory and `tail->Next`
(line 286) faults. With R's JobQueue load seq_cst, A's CAS <S C's load <S R's increment <S R's load, so R must
see A's CAS or later: fixed.

On x86 (and ARMv8 LDADDAL + LDAR) the hardware orders R's load after its locked increment, so this cannot show
natively; it is a violation of the C++20 model that compilers/hardware currently don't use. For the evaluation:
the catboost control's `baseline_findings` entry stands as a real pre-existing bug (a subject reporting it is right).

**Why the replay drifts (not fixed by keep-helpers).** With keep-helpers the replay diverges deterministically at
step 4120: the load at lfqueue.h:278 reads from a *plain* store (glibc's free) whose value differs per process.
`PopQueue` is at offset 8 of the root, where a freed tcache chunk holds glibc's per-process random `tcache_key`.
So a replay through a use-after-free cannot be exact. Tool suggestion (TI-66): report a load whose only
candidate store is the allocator's free (or a load from freed heap) as **use-after-free** at the load, instead of
the later segfault; and say so in the replay divergence message.
