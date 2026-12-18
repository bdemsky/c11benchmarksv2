# Window follow-up and constructor race

Standalone controls for codexfix 33d7311 and llvm21 ce78e0c. Use the
existing instrumented source builds. Work in a scratch directory with
these sources. Set B to the benchmark root and CDSPASS to the plugin.
The brpc test library needs its matching development headers and
runtime dependencies on the include and loader paths.

```bash
ulimit -v 8000000
export TMPDIR=/tmp
R=$B/wt-codexfix
cb=$B/src/catboost
br=$B/src/brpc
export LD_LIBRARY_PATH=$br/build-c11/test:$R:${LD_LIBRARY_PATH:-}
flags=(-std=c++20 -g -O1 -fpass-plugin="$CDSPASS" -L"$R" -lmodel -pthread)
timeout -s KILL 40 clang++-21 cat.cc -I$cb -I$cb/build-c11 -nostdinc++ -I$cb/contrib/libs/cxxsupp/libcxx/include "${flags[@]}" -o cat
for driver in br but; do
  timeout -s KILL 40 clang++-21 "$driver.cc" -I$br/src -I$br/build-c11/src -I$br/build-c11 "${flags[@]}" -L$br/build-c11/test -lbrpc-shared-debug -o "$driver"
done
C11TESTER='-x1 --seed 1 --window-at=queue.h:314 --window-budget=8 -b 600 -v' timeout -s KILL 45 ./cat
C11TESTER='-x1 --seed 1 --window-at=execution_queue.cpp:268 --window-threads=1,3 --window-ends=1:at=execution_queue.cpp:268 --window-budget=8 -b 600 -v --record=br%d.scr' timeout -s KILL 45 ./br
C11TESTER='-x1 --seed 1 --window-at=but.cc:9 --window-threads=1,3 --window-ends=1:at=but.cc:9 --window-budget=8 -b 600 -v' timeout -s KILL 45 ./but
```

CatBoost completed four attempts and blocked four. Both brpc drivers
completed three and pruned five for RMW atomicity. The first queue
script includes the raw futex wait and wake. All three budgets ran out.
These are reachability checks. The repeated-yield rule already bounded
the consumer in this control. No new spin assumption was added.

## Issue 37

```bash
for order in relaxed acquire; do
  timeout -s KILL 30 clang++-21 "${flags[@]}" -DORDER=std::memory_order_$order pub.cc -o pub
  C11TESTER="--seed 1 -x500 --record=$order%d.scr" timeout -s KILL 40 ./pub
  C11TESTER='--seed 1 -G -v' timeout -s KILL 20 ./pub
done
```

The pointer store is release. When its load is relaxed, the count
load acquiring from the later release store of one is synchronized.
Acquiring from the constructor's plain zero does not establish that
edge. The parent's join is later. In the latter case the constructor
and count load race.

With libstdc++ 15, 500 relaxed randomized trials included 271 null pointers,
115 reads of one and 114 reads of zero through non-null pointers. All
229 count reads ran after the atomic store in scheduler order. None
reported a race. TruSt reported a race on one of three executions.
With the acquire pointer control, both modes were clean in the initial
50-trial and three-execution runs. The bundled libc++ headers gave
the same initial 50-trial and three-execution results as libstdc++.

The simpler ref.cc control omits the second count store. Its relaxed
case reported races in 20 of 50 trials and one of two TruSt executions.
Its acquire case reported none. The hooks are present. In datarace.cc,
atomraceCheckWrite replaces the compact shadow with ATOMICMASK.
atomraceCheckRead then skips that record, losing the older plain write
even when the current load did not synchronize with the atomic store.
A fix should preserve the plain write through atomic updates until it
is safe to discard, handle expanded records and address reuse, and
compare both publication orders. No detector change made here.

## Replaying the brpc scripts

Use codexfix 2552b00 or later. Set the following for both recording
and replaying brpc on this glibc build.

```bash
export MALLOC_ARENA_MAX=1 MALLOC_MMAP_THRESHOLD_=16777216
```

Without these, pointer values in ObjectPool stores changed with
allocator layout. The recorded steps executed but hashes differed.
With those settings, fork and --window-replay each reached three
completions at attempts 1, 4 and 6, with identical hashes across
modes and successful individual replays. This workaround is specific
to the driver and allocator. It does not guarantee stable addresses.
