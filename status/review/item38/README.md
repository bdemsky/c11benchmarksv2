# Item 38: catboost TLockFreeQueue::Dequeue segfault (standalone repro, no eval/ files needed to read)

Binary: `src/catboost/build-c11/c11-chunk_queue-bench` (the standalone pre-eval build, Dec 9; catboost ad1bcdcf + local benchmark edits).
libmodel: c11tester codexfix 1aa3882 (the frozen tool). The default RUNPATH points at lib-next, which is too old
(no --record-findings); any codexfix build of libmodel.so should do, via LD_LIBRARY_PATH.

## Fuzz (reproduces: seed 11 crashes at execution 626 of 1000; seed 13 is clean on this binary)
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
