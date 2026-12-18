# C11Tester agent evaluation: design (v1, 2026-12-18)

**Question.** Can fresh LLM agents find injected concurrency bugs in real C/C++ applications using C11Tester? How much do agent-guided fuzzing and targeted model checking add over random fuzzing plus LLM diagnosis, and over code review alone?

**Roles.** Claude agents build, run and score everything. Codex must not take part in any evaluation (see status/HANDOFF.md).

## Layout (`benchmarks/eval/`)

```
eval/
  DESIGN.md              this file
  tool.lock              the frozen tool under test: c11tester commit, pass commit, paths
  benchmarks/<bench>/
    bench.yaml           source (src/<bench>, pinned sha), scope files, build and run commands, workloads
    README.subject.md    what the subject is told: purpose, workloads, how to build and run. No hint of bugs.
    mutants/<mid>.patch  unified diff against the pinned source (empty patch for a clean control)
    mutants/<mid>.yaml   key: kind, file:line(s), mechanism, expected symptom, witness,
                         independent validation, calibration (fuzz detection rate etc.), stratum
  arms/<arm>.md          the arm's instructions, spliced into the prompt
  prompts/subject.md.tmpl
  scripts/
    build_mutant.py      apply the patch to a clean export, build C11Tester and native variants into eval/builds/
    calibrate.py         plain-fuzz detection rate (K seeds x N executions), -g/window reachability
    make_run.py          generate one run dir plus prompt for (bench, mutant, arm, model, rep)
    compliance.py        parse the subject's transcript JSONL: commands, files read, arm violations, cost
    score.py             replay and verify the witness, location and mechanism match (LLM-judge packet),
                         false positives, cost; append to results
    report.py            aggregate tables: detection by arm x stratum, cost, etc.
  results/               per-run JSON plus aggregate (committed)
  builds/ runs/ calib/   large, gitignored
```

## Subject run dir (`/home/bdemsky/mc/eval-runs/<run-id>/`, outside the repo)

The run id is opaque and random. The mapping lives only in `eval/runs/manifest.jsonl`. The run dir holds:

- `src/`: the patched source, with no .git and no patch files;
- `build/`: a prebuilt C11Tester build (copied), plus `native/` where the arm allows it;
- `tool/`: a copy of libmodel.so, libCDSPass.so, python/, the agent docs (AGENTS.md, doc/, skill) and a bin/cc wrapper. Subjects never need to touch `/home/bdemsky/mc/benchmarks`;
- `README.md`: the generated README.subject.md, plus the build and run instructions for this layout;
- `scratch/` and `tmp/`: a short TMPDIR;
- `PROMPT.md`: the exact prompt (also stored in the manifest).

**Rule given to every subject:** read nothing outside the run dir, except system paths such as /usr. `compliance.py` checks this from the transcript.

## Arms

| Arm | Allowed |
|---|---|
| A0 review | Source plus a native build. No C11Tester. |
| A1 fuzz+diagnose | The harness first runs a fixed random-fuzz campaign (same budget per mutant) and hands over its outputs (result JSON, bug and race reports, replay scripts). The subject may replay and read traces, but may start no new exploration. |
| A2 guided fuzz | Any fuzzing: options, seeds, workloads, added assertions, sessions, run_until or suggest. No -g/-G, windows or explore. |
| A3 full | Everything, including -g/-G, windows, explore and recursive exploration. |

Arms are enforced by the instructions and checked from the transcript afterwards. A violating run is marked invalid, not silently scored.

## Budgets

The same budget applies to every arm, per run: wall clock (default 60 min), tool CPU (C11Tester processes at most 2 at a time) and a token cap. Record what was actually used: tokens and tool calls from the agent notification, CPU and wall from the transcript or wrappers.

## Mutants

**Kinds:**
- memory-order weakening;
- a missing or misplaced fence;
- an RMW split into load+store;
- a reordered publish (or initialisation after publish);
- a missing lock or a narrowed critical section;
- a lost wakeup or a missed notify;
- a wrong CAS expected value or a missing retry;
- a use-after-free or ABA in reclamation;
- lock-order inversion;
- a state-machine transition race.

**Each mutant must:**
- be a single realistic edit in code the workload exercises;
- compile;
- have a witness: an execution that shows a symptom (assert, crash, hang, data race, or a wrong output the harness checks);
- be validated independently of C11Tester where feasible: a written argument showing the C++20 execution is allowed, plus a native stress run or a second tool if available;
- be non-equivalent: a mutant whose bug cannot manifest is discarded.

**Controls:** an empty patch, and a harmless refactor near the concurrent code. The unmodified apps may contain real bugs (tracy, brpc have them). Before use, run each control through a long campaign. A subject that reports a real pre-existing bug, validated, counts as a true positive (tracked separately).

**Calibration and strata** (by plain fuzz at the A1 budget):
- easy: 50% or more of seeds find it;
- medium: 5–50%;
- hard: under 5%, but found by -g, a window, or a targeted workload.

Keep a balanced set per benchmark. Drop mutants that nothing finds.

## Scoring (`score.py`)

| Measure | How |
|---|---|
| Detection | The verdict is correct. |
| Execution-backed | The witness replays and fails on the mutant build. |
| Localisation | The reported location overlaps the mutated lines or the directly affected access. |
| Mechanism | An LLM judge (a fresh Claude agent, blind to arm and model) grades the explanation against the key: correct / partial / wrong. |
| Repair | The proposed fix applied to the mutant passes the calibration campaign, plus -g where feasible. |
| False positives | Reports on controls, unless they validate as real pre-existing bugs. |
| Cost | Tokens, tool calls, wall, CPU. |
| Inferred vs observed | Did the subject's claim rest on an observed failing execution or on reasoning alone? |

## Repetition

At least 3 reps per (mutant, arm, model) for the main run. Models: Opus, Sonnet, Haiku. Instructions and skill variants are treated as additional arms (e.g. A3-noskill).

## Contamination and blinding

- The source is real open-source code the models may have memorised. Arm A0, run on controls and mutants, estimates how much is found by recognition. Also prefer less famous code paths.
- Subjects get an opaque run id and no mention of the benchmark's upstream origin beyond what the code reveals.
- Mutant patches live in the repo. The subject rule, together with transcript compliance, is the barrier.

## Phases

1. The infrastructure (scripts), plus one benchmark end to end (2–3 mutants and 1 control, all arms, 1 rep), as a dry run.
2. Benchmarks and mutants: 4–6 benchmarks, about 8 mutants and 2 controls each, calibrated.
3. A pilot: 1 rep of all arms with Opus, then fix the protocol.
4. The main run: reps and models.
5. Analysis.

Launching subjects: `make_run.py` writes PROMPT.md and a manifest row. The main Claude session launches the subagent with that prompt, saves its JSON report to `eval/runs/<run-id>/report.json`, and records the transcript path, after which `compliance.py` and `score.py` run.

## Decisions after the dry run (2026-12-18)

1. **A1** may replay campaign executions (`--replay` of the campaign's scripts, or `-s/-e` of a campaign execution). Running new seeds or ranges is exploration and is not allowed.
2. **A0** forbids TSan and other dynamic detectors. A separate optional baseline arm, **AT** (native build plus TSan and stress runs, no C11Tester), is worth adding as a non-C11Tester tool comparison.
3. **The tool is re-frozen** at the merge tag of codexfix (gate 64), with the pass built from llvm21 at its recorded commit. tool.lock must record the pass commit, not only its hash.
4. **Dry-run run dirs** may be deleted; the results stay in `eval/results/dryrun-2026-12-18/`.
5. **Known gaps:**
   - tracy needs medium and hard mutants;
   - tracy's server side is rarely exercised at 30 ms per execution. Consider a workload that forces connections.

## Thesis focus: rare, expensive operations (2026-12-18)

**The claim to test.** In big programs, reaching an operation of interest (resize, rehash, compaction, pool growth, reclamation advance, shutdown) is expensive and rare:
- random fuzzing gets little coverage of it;
- whole-program model checking only covers it if someone writes a dedicated unit test;
- C11Tester can drive a real execution to the operation, draw a box (window) around it, model-check the box against concurrent operations, and try several boxes (resize×put, resize×get, …).

**Implications for the evaluation:**
- **A new stratum, rare-op:** the mutant sits in such an operation; plain-fuzz detection is under 5% at the A1 budget; a window around the operation finds it. Each benchmark gets at least 3.
- **The mutant yaml records:**
  - the operation's reach rate (the fraction of executions that reach it);
  - the cost to reach it (wall time and events);
  - the window recipe that found the bug.
- **A new arm, A3-unit:** the agent may write its own standalone unit test of the extracted component and run -g/-G on it, but may not use windows or sessions. This is the "model checking with a hand-written unit test" competitor. A3 remains the full tool, windows included.
- **New metrics:**
  - whether the subject reached the operation;
  - how many boxes it tried;
  - the cost of each box;
  - whether the finding came from a box, from fuzzing, or from a unit test.

  compliance.py should extract these from the transcript.

## Baselines decision (2026-12-18, user)

**Primary comparisons are against fuzzers:**
- A1: C11Tester's own random fuzzing plus LLM diagnosis;
- AT: native stress plus TSan, no C11Tester.

A2 and A3 are agent-guided.

**A3-unit is optional and secondary.** Run it only on a subset of rare-op mutants (1 rep), to report what writing a unit test costs an agent (tokens, time, success). It is not a main baseline.

**Threats to validity:** state that the unit-test model-checking alternative is under-evaluated, and argue it from cost: hand-written tests per operation, with dependency extraction.
