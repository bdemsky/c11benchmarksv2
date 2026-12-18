## This directory

| path | what |
|---|---|
| `src/` | the source (do not modify; copy it to `scratch/` to experiment) |
| `build/native/test_small` | the workload, native build (`test_small.cpp` next to it is its generated source) |
<!--c11-->| `build/c11/test_small` | the workload built with C11Tester's LLVM pass and libmodel |
| `tool/` | C11Tester: `libmodel.so`, `libCDSPass.so`, `python/` (the `c11t` package), `bin/cc`, `bin/c++` (compiler wrappers), docs (`AGENTS.md`, `doc/`, `.agents/skills/c11tester/SKILL.md`) |
<!--/c11-->| `build/server/tracy-capture` | the capture server (native) |
| `harness/` | `build.sh` (build the workload), `run.sh` (run it with a server loop), `make_test_small.py` |
<!--campaign-->| `campaign/` | the outputs of a C11Tester fuzzing campaign on `build/c11/test_small` (see `campaign/CAMPAIGN.md`) |
<!--/campaign-->| `scratch/` | yours: copies, builds, scripts, notes |
| `tmp/` | your TMPDIR and XDG_RUNTIME_DIR |

## Build

```
R={{RUN_DIR}}
cp -a $R/src $R/scratch/src                                         # edit the copy
$R/harness/build.sh $R/scratch/src $R/scratch/native native         # native build
<!--c11-->TOOL=$R/tool $R/harness/build.sh $R/scratch/src $R/scratch/c11 c11   # instrumented build
<!--/c11-->```

`build.sh` takes `ITERS=<n>` (loop bound, default 2). A build takes about 10 seconds.

## Run

`harness/run.sh <program>` starts the capture server loop on a free port, runs the
program in the current directory and returns the program's exit status. `TMO=<sec>`
bounds the program (default 600); `NOSERVER=1` runs it without a server.

```
mkdir -p $R/scratch/w && cd $R/scratch/w
export TMPDIR=$R/tmp XDG_RUNTIME_DIR=$R/tmp
ulimit -v 8000000
timeout -s KILL 120 $R/harness/run.sh $R/build/native/test_small
<!--c11-->C11TESTER='-x100 --record-findings=case%d.scr' timeout -s KILL 600 $R/harness/run.sh $R/build/c11/test_small
<!--/c11-->```
<!--c11-->
`C11TESTER` holds C11Tester's options (see `tool/AGENTS.md`); `C11TESTER=-h` lists them.
For the Python package: `PYTHONPATH=$R/tool/python`, `lib=$R/tool`. A program run
through `harness/run.sh` keeps its server loop for the whole C11Tester run; with the
Python package, start the server loop yourself or use `NOSERVER=1` semantics (no server).
<!--/c11-->
