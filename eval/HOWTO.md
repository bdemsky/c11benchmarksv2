# Eval HOWTO

All commands run from `/home/bdemsky/mc/benchmarks/eval`. Scripts are Python 3 with PyYAML.
Every tool process they start runs under `ulimit -v 8000000` and `timeout -s KILL`, at most
2 at a time. Large outputs go to `builds/`, `calib/`, `runs/` (gitignored) and
`/home/bdemsky/mc/eval-runs/` (subject run dirs).

## 0. The frozen tool (once per tool version)

```
git -C /home/bdemsky/mc/benchmarks/wt-codexfix worktree add --detach builds/tool-src codexfix
(cd builds/tool-src && ulimit -v 8000000 && timeout -s KILL 900 make -j8 libmodel.so)
python3 scripts/freeze_tool.py builds/tool-src      # -> builds/tool/<commit>/, tool.lock
```

`freeze_tool.py` copies libmodel.so, libCDSPass.so (default from `lib-next/`; `--pass`),
include/, python/, AGENTS.md, doc/, the skill, and writes `bin/cc`, `bin/c++` wrappers
(clang-21 + the frozen pass + libmodel; rpath `$ORIGIN/../../tool` first, so a binary in a
run dir's `build/<kind>/` loads the run's own `tool/`). `tool.lock` records the commit and
hashes; `run_doc_exclude` lists doc files left out of run dirs (they name benchmarks).
Build cache keys include the tool hashes, so a refreeze rebuilds every mutant.

## 1. Add a benchmark

Create `benchmarks/<bench>/` (see `benchmarks/tracy/` as the example):

- `bench.yaml`: `source` (repo, pinned sha, `drop` paths), `scope` (files for mutants),
  `build` (`script` called as `script <src> <out> <kind>` with `TOOL=<tool dir>`; `kinds`;
  `inputs` hashed into the cache key; `copy` extra files into the build; `timeout`,
  `vmem_kb`, `env`), `harness` (files copied into run dirs), `run` (`cmd` with
  `{harness}`, `{prog}`; `prog` with `{build}`, `{kind}`; `env`), `baseline_findings`
  (regexes for real pre-existing findings), `calibrate` (seeds, executions, timeout,
  extra_options), `a1_campaign` (seeds, executions).
- `harness/`: the build and run scripts (copies of `scripts/<bench>/` logic; the originals
  are frozen). The build script must use `-ffile-prefix-map` so binaries do not name the
  build cache path (which contains the mutant id).
- `README.subject.md` (what the subject is told; no bug hints) and `README.howto.md` (the
  run dir layout and commands; `{{RUN_DIR}}`; `<!--c11-->…<!--/c11-->` is dropped for A0,
  `<!--campaign-->…<!--/campaign-->` kept only for A1).

## 2. Add a mutant or control

```
# make the edit in an export, then
diff -u a/<file> b/<file> > benchmarks/<bench>/mutants/<mid>.patch   # headers: a/<path> b/<path>, relative to the source root
```

`mutants/<mid>.yaml` (see `benchmarks/tracy/mutants/m01.yaml`): `id`, `kind` (`control` for
controls), `description`, `files`, `lines` (`file:lo-hi` in the mutated source),
`affected` (other accepted locations), `mechanism`, `expected_symptom`, `symptom`
(`races`: regexes over "site function" of race reports; `bugs`: regexes over bug names),
`witness`, `validation`, `fix`. Controls: empty patch plus `preexisting` (real bugs).

```
python3 scripts/build_mutant.py <bench> <mid>          # -> builds/<bench>/<mid>/current
python3 scripts/calibrate.py <bench> <mid> [--native-runs 30] [--try-g 60] [--window SPEC]
python3 scripts/calibrate.py <bench> c00 --seeds 20 --execs 1000 --native-runs 30   # controls: long
```

`calibrate.py` writes `calibration:` (rate, seeds, first executions, symptoms, other new
findings, -g/window/native results, a witness run dir with `case*.scr`) and `stratum:`
(easy >= 50%, medium 5-50%, hard < 5% but found by -g/window, unfound, control) into the
mutant yaml (the yaml is rewritten by PyYAML: keep comments out of it). Check the
control's `other_new_findings`: anything there is either a new pre-existing bug (add it
to `baseline_findings` and the control's `preexisting`) or noise.

## 3. Generate a run

```
python3 scripts/make_run.py <bench> <mid> <A0|A1|A2|A3> <model> <rep> [--minutes 60]
# prints the run id and /home/bdemsky/mc/eval-runs/<run-id>/PROMPT.md
```

A1 runs its fuzz campaign (`a1_campaign`, random seeds) into the run dir's `campaign/`
first. The manifest row (`runs/manifest.jsonl`) holds the mapping and the prompt.

Launch (main session): one fresh subagent per run, model as in the manifest, prompt =
the PROMPT.md text, at most 2 runs with tool processes at once. Afterwards:

```
mkdir -p runs/<run-id>
# save the subject's final JSON as runs/<run-id>/report.json
# save the notification's cost as runs/<run-id>/meta.json:
#   {"tokens": N, "tool_uses": N, "duration_ms": N, "transcript": "<path to the agent's .jsonl>"}
python3 scripts/compliance.py <transcript.jsonl> --run <run-id>     # -> runs/<run-id>/compliance.json
```

## 4. Score

```
python3 scripts/score.py <run-id>            # -> results/<run-id>.json, results/judge/<run-id>.md
```

It replays the witness on the cached mutant build (and the subject's own build if the
witness names one in scratch/), up to 3 attempts (tracy's server makes replays diverge;
the symptom usually reappears anyway), scores localisation (overlap with `lines` or
`affected`, +-3 lines; 0.5 for the same file within 30 lines or the key function),
applies the `fix` diff on top of the mutant, rebuilds and reruns the calibration
campaign (passes: no seed shows the key symptom or a new finding), and writes the blind
judge packet. Give the packet (only that file) to a fresh Claude agent; record its grade:

```
python3 scripts/score.py <run-id> --judge correct|partial|wrong --judge-note "..."
```

A buggy verdict on a control is a false positive unless validated as a pre-existing bug
(`preexisting_match` lists candidates); edit `false_positive` in the result after
validation.

## 5. Report

```
python3 scripts/report.py [--bench <bench>]    # -> results/summary.md
```

## Cleanup

Run dirs contain read-only hard links into `builds/`; never `chmod` the files (that
changes the cache too). Delete a run dir with:

```
find /home/bdemsky/mc/eval-runs/<run-id> -type d -exec chmod u+w {} + && rm -rf /home/bdemsky/mc/eval-runs/<run-id>
```

Build caches: `chmod -R u+w builds/<bench>/<mid>/<key> && rm -rf builds/<bench>/<mid>/<key>`.

## Dry run (2026-12-18, tracy)

`benchmarks/tracy`: client workload (size-reduced `tests/tracy/test.cpp`, instrumented
client library) against the native `tracy-capture` (bring-up binary, restarted per
session on a free port). Mutants `m01` (TracyLfqCommit release -> relaxed) and `m02`
(QueueSerialFinish unlocks before commit_next), control `c00` (empty). Calibration
(10 seeds x 200): both mutants easy (10/10; m01 first hit at execution 1-71, m02 at 1);
m02 is also found by `-g` in 1 execution, m01's `-g` run (60 s) is incomplete without a
hit; native stress (30 runs each) shows nothing. Control (20 x 1000): only the real
pre-existing race in `GetThreadNameData` (TracySystem.cpp:242/246, relaxed head load),
in every seed, ~0.5-1% of executions; it is in `baseline_findings` and in c00's
`preexisting`, with the server's known lost wakeup. Replays of tracy witnesses diverge
(the server's real socket timing), but the symptom recurs; score.py takes any of 3
attempts. Mock reports for all four arms of m01 plus one control run were scored;
results are in `results/dryrun-2026-12-18/` (not real subjects).
