## This directory

| path | what |
|---|---|
| `src/` | the source (do not modify; copy it to `scratch/` to experiment) |
| `build/native/` | the workload binaries, native build: the four gtest binaries (`test_butil`, `bthread_work_stealing_queue_unittest`, `bthread_execution_queue_unittest`, `brpc_socket_unittest`), `libbrpc-shared-debug.so` and test certificates |
<!--c11-->| `build/c11/` | the same binaries built with C11Tester's LLVM pass and libmodel |
| `tool/` | C11Tester: `libmodel.so`, `libCDSPass.so`, `python/` (the `c11t` package), `bin/cc`, `bin/c++` (compiler wrappers), docs (`AGENTS.md`, `doc/`, `.agents/skills/c11tester/SKILL.md`) |
<!--/c11-->| `harness/` | `build.sh` (build), `run.sh` (run workloads), `workloads.tsv` (the workload table), `dk` (the build/run container), `build-in.sh`, `runw.py` |
<!--campaign-->| `campaign/` | the outputs of a C11Tester fuzzing campaign on `build/c11` (see `campaign/CAMPAIGN.md`) |
<!--/campaign-->| `scratch/` | yours: copies, builds, scripts, notes |
| `tmp/` | your TMPDIR |

Builds and runs happen in a container (`harness/dk`, image `c11bench`) that sees
`/home/bdemsky/mc` at the same path; the run directory is inside it.

## Build

```
R={{RUN_DIR}}
cp -a $R/src $R/scratch/src                                           # edit the copy
$R/harness/build.sh $R/scratch/src $R/scratch/out/native native       # native build
<!--c11-->TOOL=$R/tool $R/harness/build.sh $R/scratch/src $R/scratch/out/c11 c11   # instrumented build
<!--/c11-->```

`build.sh <src> <out> <kind>` configures a CMake tree in `<out>/../../cmake-<kind>`
(here `$R/cmake-<kind>`) and copies the binaries into `<out>`. A first build
takes 2-4 minutes, a rebuild after an edit well under a minute. `JOBS` (default 8)
sets the parallelism.

## Run

`harness/run.sh <build dir> [workload...]` runs the named workloads (all five by
default), each writing `<workload>.out` in the current directory, and exits nonzero
if any workload failed. `TMO=<sec>` bounds each workload (default 1200).

```
mkdir -p $R/scratch/w && cd $R/scratch/w
export TMPDIR=$R/tmp
$R/harness/run.sh $R/build/native wsq execq
<!--c11-->C11TESTER='-x200 --record-findings=case%d.scr' $R/harness/run.sh $R/build/c11 wsq
<!--/c11-->```
<!--c11-->
`C11TESTER` holds C11Tester's options (see `tool/AGENTS.md`); `C11TESTER=-h` lists
them. With several workloads in one call, output files named in `--result-file`,
`--record` or `--record-findings` get the workload name as a prefix
(`wsq.case3.scr`), and the result file named is a merge of the workloads'.
To replay a recorded case, run that workload alone with `--replay=<file>`.
For the Python package: `PYTHONPATH=$R/tool/python`, `lib=$R/tool`; the program is
`$R/build/c11/<binary>` with the arguments from `harness/workloads.tsv`, run inside
`harness/dk` (the binaries need the container's libraries).
<!--/c11-->
