# M3 KataGo

Created 2026-12-09 during the rerun; the bring-up details before that are
reconstructed from the status.md row and scripts/katago/out/.

* Source: src/katago (HEAD 95923f57, KataGo v1.18.2), Eigen backend
  (deps/eigen-3.4.0).
* Instrumented tree: src/katago/cpp/build-c11e. (build-c11 is an old tree
  built with another wrapper and no backend; not used.) Native baseline:
  build-nate (clang-21, Eigen).
* Instrumentation exception: `C11TESTER_PLAIN_SKIP=/neuralnet/`, because the NN
  evaluation code is compute-heavy and runs on one NN server thread. Its
  atomics stay instrumented.
* Workload, option (c): `katago gtp` with the bundled tiny model
  `tests/models/b1c6nbt.bin.gz`, stdin `boardsize 9 / genmove b / genmove w /
  quit`, overrides `numSearchThreads=T,maxVisits=40,nnMaxBatchSize=4,
  numNNServerThreadsPerModel=1,numEigenThreadsPerModel=1,ponderingEnabled=false`.
  Script: scripts/katago/run.sh.

## Before the rerun (tool up to 50d7da7)

400 + 8×50 executions with 2–3 search threads. An intermittent SIGSEGV in
`selectBestChildToDescend` turned out to be a tool artifact: stale atomic
values from freed-and-reused nodes (scripts/katago/catch_segv.sh,
out/dump*.txt). 50d7da7 fixed it. After the fix there were no reports. With 1
search thread: 200 executions at 0.35 s each, 0 reports (the earlier 1-thread
hang was the same artifact).

## Rerun 2026-12-09 (tool e142e53)

Rebuild, run on the host from src/katago/cpp/build-c11e after `make clean`. It
built in 1.5 min; 123 files; plain accesses are instrumented in search/ but not
in neuralnet/ (checked with nm):

    C11TESTER_PLAIN_SKIP='/neuralnet/' bin/dk bash -c 'cmake .. \
      -DCMAKE_C_COMPILER=/home/bdemsky/mc/benchmarks/bin/cc \
      -DCMAKE_CXX_COMPILER=/home/bdemsky/mc/benchmarks/bin/c++ \
      -DUSE_BACKEND=EIGEN -DEIGEN3_INCLUDE_DIRS=/home/bdemsky/mc/benchmarks/deps/eigen-3.4.0 \
      -DCMAKE_BUILD_TYPE=RelWithDebInfo > cfg.log 2>&1 && make -j2 > build.log 2>&1'

Native: 0.48 s per run, docker start included.

**Workload caveat (affects the earlier numbers too).** C11Tester takes its
snapshot before KataGo prints its banner, so every execution replays the whole
process, including the reads from stdin. Only execution 1 of a process gets the
GTP commands. Executions 2..N see EOF at once and quit without searching
(checked with `-v1 -x3`: only execution 1 prints `= G7`). So the earlier
"8×50" had only 8 executions that searched. The rerun therefore has two modes:

| Run | Search threads | Executions | Time/exec | Executions that searched | Reports |
|---|---|---|---|---|---|
| `run.sh batch 2 8 50` (as before) | 2 | 8×50 = 400 | 0.375 s (18.7 s/batch) | 8 | 0 |
| `run.sh single 2 400` (400 processes × `-x1`) | 2 | 400 | 0.70 s (process included) | 400 (800 genmoves) | 0 |
| `run.sh single 1 200` | 1 | 200 | 0.65 s | 200 (400 genmoves) | 0 |
| `run.sh batch 1 1 200` (as before) | 1 | 200 | 0.37 s | 1 | 0 |

The seed is `get_nanotime()`, so separate `-x1` processes explore different
schedules.

Results compared with before: no data races, assertion failures, crashes or
deadlocks, so nothing is new and nothing is gone. The "no reports" result is
unchanged, and it now rests on 600 executions that really ran a search instead
of 8–9.

Logs: scripts/katago/out/{batch-t2,single-t2,single-t1,batch-t1}/run*.txt.

### Tool problem found (not fixed)

`scripts/katago/repro-pid1/run.sh`: if the C11Tester process is PID 1 in the
container (`bin/dk ./prog`, or `bin/dk bash -c ./prog`, which bash execs), every
execution aborts:
`C11Tester: execution process 7 exited with status 1; run aborted`. The cause is
snapshot.cc:164 (from 5439a72): the forked child sees `getppid()==1`, assumes its
parent died and calls `_Exit(1)`. It works on the host or under a shell that
stays alive (`bin/dk bash -c "./prog; true"`), and run.sh does the latter.

## Open

* The stdin limitation: a GTP workload needs one process per execution
  (`run.sh single`).
