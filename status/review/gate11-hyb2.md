# Gate 11: hybrid step 2, the mode flag and the Controller (branch hyb2-ctrl)

Reviewed: `git diff next..hyb2-ctrl` in /home/bdemsky/mc/benchmarks/wt-hyb2. The commits are 9bc6761 (Controller,
exec_mode, Random/Trust/Script, --record/--replay), bfb850f (merge of next 0287209) and e8f76eb (memop race report
out of line).

Design: mode-switch-design-v3.md §7 step 2, and mode-switch-design.md §7 for the Controller interface.

**Build.** The worktree's libmodel.so was up to date (`make -q` returned 0). The plugin was
lib-next/libCDSPass.so. The base is `git archive next`, built in scratch `base/`.

**The author's report was not attached to the brief.** I checked the "same seed" claim myself (see below).

**Scratch directory:** /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate11/
- `hand/` holds the hand-written programs and scripts, including every reproducer below.
- `rrf/`, `rrg/` and `rrg` + `rrgf-result.txt` hold the record/replay sweeps.
- `detn/` and `detn-result.txt` hold the base-vs-new hash comparison.
- `g/` and `g-result.txt` hold the -g count comparison.
- `cmp-*.txt` hold the compare.py results and `perf/` the timings.

## Verdict

**There are two major findings, both on the same code path.** In fuzzing, `rf=plain:V` makes a read read a
*fabricated* write instead of diverging:
- when the location has no plain write of value V among the read's candidates; or
- after the step has diverged.

The result is an execution that C11 does not allow. A hand-written message-passing script hits a false assertion
with no divergence message. Recorded scripts never take this path in a harmful way, so recorder → replay is
unaffected. Hand-written scripts are the intended LLM use, though, and they hit it directly.

Everything else on the bar holds:
- **Regress:** 592/592.
- **-g counts:** identical on all 228 -g option sets. compare.py gives identical results.
- **Fuzzing traces:** identical to base under the same seed on all 179 closed option sets, plus 16 extra
  seed/-w/-T runs.
- **Throughput:** within noise.
- **Fuzz record → replay:** reproduces every closed regress execution sampled (499/499 that are closed).
- **-g → -g replay:** reproduces 771 of 800 samples. The rest are reported, not silent. Three of the causes are worth
  fixing (minors 10-12).

There are 18 minor findings and 3 constraints.

## What was checked

| Check | Result |
|---|---|
| `test/regress/run.sh` (CDSPASS = lib-next) | **592 passed, 0 failed** |
| Remaining raw `trust` mode tests | None. `git grep` leaves only `trust = new TrustDriver()`, the forked child's `trust = NULL`, and the declaration. Every other use is `trust->` behind `trust_mode()` |
| -g counts, base vs new, on every -g/-G EXPECT option set (228) | All `TruSt: ... executions` lines and exit codes identical. The 6 differences are `time in executions` lines |
| compare.py on genmc `tests/correct/litmus` + `data-structures`, base vs new | Identical: OK 184, OK* 1, SKIP 5, FAIL 3. The 3 FAILs are compile failures, in both |
| Fuzzing trace hashes, base vs new, same seed, on every fuzzing EXPECT option set (185) | See below: 179 identical; the 6 that differ are not closed |
| Extra RNG-order runs (`-x200 -w2 --seed 0xabc`, `-x200 -T 3 --seed 0x5151`) on cas-fail-order, weak-cas-spurious, cond-no-steal, cond-condattr-clock, sem-sb, dl-barrier, atomic-wait-lost-wakeup, cxa-guard-throw | 16/16 identical, 200 executions each |
| `--record` does not perturb hashes (8 tests, -x30) or -g counts (6 tests) | Identical |
| Fuzz record → replay → re-record (every fuzzing option set; per outcome the first 2 and the last script) | 499 OK out of 520. See "Sweep failures" |
| -g record → -g replay → re-record (every -g option set, same sampling) | 771 OK out of 800 |
| -g record → fuzz replay (complete/buggy scripts, 481) | 198 match. The other divergences are primitives, mixed-size accesses, SC, pthread_exit and -G past-bug (all known out of scope or listed in doc §5), except minor 17 |
| Throughput (CPU time, base vs new) | No regression. Details below |
| Parser: missing file, directory, 30 malformed lines, binary data, CRLF, a 104 MB / 1M-step script | Errors are clear, with exit code 1, except minor 9. The 1M-step script parses and replays in 0.5 s |
| Hand-written scripts: same-value writes, T.k/val/plain naming, RMW, weak CAS (fuzz and -g), notify/spurious edits, misaligned steps, end stop, --exec/--seed interplay | Majors 1-2 and minors 1-7 |

**How the hashes were compared.** Raw hashes differ between any two builds of libmodel. With ASLR off, every mapping
after libmodel (libc, the snapshot heap, thread stacks) moves with libmodel's size. Locations inside libmodel
(`tj_done`, channel words) move as well. So both trees were rebuilt with two changes:
1. The author's `norm.py` was applied, which hashes addresses inside libmodel as a constant.
2. Base was padded with a 36 KB `.rodata` array, so that both libraries map exactly 0x34c000 bytes.

Under those builds:
- 179 option sets are identical. These include cas-narrow-convert and call-once-throw.
- 6 differ, none of them closed:
  - aslr-reexec, seed-determinism and script-replay fork and exec children and read their output through pipes;
  - fd-pipe-full-fork has a native child;
  - two seed-options runs use `--keep-aslr`.

**Throughput.**
- aloop (1.2M ops): 0.984 → 0.993 s.
- mloop: 0.249 → 0.255 s, medians 0.252 → 0.255.
- sem-sb, dl-barrier, atomic-wait, cond-no-steal and cas-fail -x3000 all move within ±4% wall time, both ways.
- seqlock-fence -x3000 looked +4% on wall time over 5 runs. Over 11 interleaved runs, CPU time (user+sys) is
  2.756 s (base) and 2.711 s (new).

**Weak-CAS draw and snapshot layout.**
- The weak-CAS rule is unchanged: `pickBool(CK_WEAKCAS_FAIL)` performs the same draw in the same place.
- `ChoiceState` (no vptr, plus 8 bytes of script state) has the size of the old `Fuzzer` (vptr + vector + rng), so the
  snapshot heap layout is unchanged. The identical hashes confirm it.
- New allocations during an execution go only to the model heap: `StepNames` PVecs and `Recorder` text. Nothing
  whose address can become a location or value is allocated during an execution.

**e8f76eb** keeps the behaviour: the write check marks the race as reported, the read check does not. It is a pure
outlining.

**Mode conversions.** Each `trust`→`trust_mode()` change is 1:1. `exec_mode` is set at `controller_init`
(model.cc:192), before `trust` is created (model.cc:210). Nothing between those two lines calls `trust_mode()`.

The forked native child (pipe.cc fork) resets both `exec_mode` and `trust`. In the child:
- the controller is never consulted, because its model actions run natively;
- `trust_thread_done` writes only under `genmc_events`, and that store also runs natively.

## Major findings

### M1. `rf=plain:V` fabricates a write when no plain write of value V is a candidate: false bugs with no divergence

`ScriptController::matchRF` (controller.cc:331-341) handles a `SRF_PLAIN` step with no matching NONATOMIC_WRITE
candidate as follows:
1. It sets `dropAll`, and `pickRF` returns -1.
2. `process_read` (execution.cc:872-877) then clears **every real candidate**.
3. `convertNonAtomicStore` then makes a new relaxed NONATOMIC_WRITE holding the location's *current memory
   contents*.
4. If those contents equal V, the read reads this fabricated write. Nothing is printed.

The fabricated write has no release semantics, so an acquire load that "reads 1" from it does not synchronize.

Reproducer (`hand/mp.c`, message passing; `hand/mp.scr`):

```
c11tester-script 1
1
1
1
2
2          # data = 1
2          # flag = 1 (release)
3
3 rf=plain:1   # flag
3 rf=plain:0   # data
```

- `C11TESTER="-x1 --replay mp.scr" ./mp` gives `[BUG] Program has hit assertion ... mp.c line 12`, and no
  "diverged" line.
- The same program gives 0 buggy executions under `-x2000` and under `-g` (2 executions).
- With `-g` the same script correctly diverges ("not a candidate (candidates: plain:0 2.3)"), because `dropAll` is
  fuzzing-only.
- With `rf=2.3` the bug disappears.

The doc defines `plain:V` as "the location's plain contents, value V (its initial value, or a non-atomic store)". An
LLM can easily write `plain:1` for a value it believes is "in memory". The run then reports a bug the program does
not have. The same path also accepts `plain:1` in `hand/c.scr`: it reads a fabricated copy of 2.3's value instead of
2.2 or 2.3, and the trace hash covers neither change.

### M2. After a `plain:V` step diverges, the "controller chooses from here" continuation reads the fabricated write: false bugs

When the current contents do not equal V:
1. The second `pickRF` sees only the fabricated candidate.
2. It diverges, listing `candidates: plain:1`. The real candidates (2.3, plain:0) are not shown.
3. It then calls `fallback->pickRF(read, cands)` over that one-element set.

So the read still reads the fabricated, non-synchronizing write.

Reproducer: `hand/mp3.scr` is mp.scr with `3 rf=plain:7` in place of the flag step, and nothing after it.

- `C11TESTER="-x50 --seed 3 --replay mp3.scr" ./mp` → 50 divergences, and **26 of 50 executions buggy** (MP
  assertion).
- The program has no buggy execution.

After a divergence the user is told the controller decides. Bugs found from there look real.

**Fix for both majors.** Do not clear the candidate set on a `plain:V` miss.
1. Test the real candidates with `r_modification_order` without committing to one. Take the fallback only if all of
   them are inconsistent, which is the only case where a recorded script can say `plain:V` for the fallback.
2. Otherwise diverge and list the real candidates.
3. On divergence, give the fallback controller the original set.

## Minor findings

1. **The T.k definition in doc/scripts.md §3.2 is wrong, and following it names the wrong write silently.**
   - The doc says "k is the number of steps of thread T up to and including the writing step".
   - The code counts *actions* (`StepNames::note` runs in `take_step`). A "leaves its wait" step is a step with no
     action.
   - In `hand/tk.scr`, thread 2's steps are: start, lock, wait, leaves, lock, unlock, store 2, store 3. The recorder
     names the store of 3 as `2.7`, but counting steps per the doc gives 2.8. By the doc's count, `2.7` is the
     store of 2.
   - Fix the doc. Better still, print each write's `T.k` in the recorder's comment (for example `# [2.7] store ...`),
     so nobody has to count.
2. **`val:V` with several matching candidates picks silently, and not the one the doc implies.**
   - The doc says "the last one among the candidates". `matchRF` keeps the last match in `build_may_read_from`'s
     order, which is not mo order.
   - In `hand/h1` (thread 2 stores 1 relaxed, then 1 release), `rf=val:1` picks 2.2, the relaxed store, not 2.3.
   - Both executions are legal, but the user cannot know which one ran.
   - Diverge or warn on an ambiguous `val:`, or define it as the mo-latest match.
3. **`val:-1` does not match a 32-bit store of -1**: the value is stored as 0xffffffff and compared as 64 bits
   (`hand/neg1.scr`: "not a candidate (candidates: plain:0 2.2)"). The doc advertises negative decimals. Compare at
   the access size (`valequals`).
4. **Divergence messages hide what happened.**
   - "thread 3's action made no rf choice" does not say what the action was (type, location, source position).
   - "not a candidate (candidates: plain:0 2.2)" gives no values, so the user cannot see that 2.2 holds 0xffffffff.
   - "made no notify choice" is also printed when `notify_one` had no waiters.
   - Include the action's comment text, and candidate values.
5. **`--exec N --replay file` is refused** with "--exec needs the session's --seed" even though the file has a `seed`
   line. The check runs in `parse_options`, before `controller_init` applies the script's seed.
6. **`exec N` silently overrides `-x`.**
   - Every recorded script has an `exec` line.
   - The §6 workflow ("delete the steps after the interesting point and add `end random` to fuzz from there") with
     `-x100` runs one execution, with no message (`hand/pre.scr`).
   - Either say so, or let an explicit `-x` win and use the script's seed for its executions.
7. **A `cas-fail` on a weak CAS that reads a non-expected value is accepted and consumed with no effect.** The CAS
   fails anyway, and a re-record drops the token (`hand/wc2.scr`). It is harmless, but a hand-written mistake goes
   unreported.
8. **Replay results are not in the exit status.** Divergence, `trace hash differs` and "ended after N of M steps" all
   exit 0. Regression suites built from scripts must grep. Also, the options of the run are not recorded in the
   script: -g/-G, -b, -T, -w, -m. A `-g -b 100` script replayed without `-b` is a different exploration.
9. **Parser edge cases.**
   - `--replay` on a directory, or a file whose read fails, is treated as an empty script with no message.
   - A NUL byte silently truncates its line.
   - Duplicate `cas-fail` and duplicate `notify=` are accepted; for `notify=`, the last wins.
   - `epoch R` without `:M` is rejected, though `--epoch R` accepts it.
   - An empty script gives no warning.
10. **A -g → -g replay of execution k > 1 alone can change event locations.**
    - Canonical thread ids depend on exploration history. The `tj_done` slot and the rwlock word therefore move.
    - Examples: `rwlock-canonical-slot.c -g` r2 and `trust-na-write-moves.c -g` r2 show "trace hash differs" while
      following every step.
    - Doc §4 says "any -g execution can be rerun alone".
11. **A -g → -g replay of a timeout-granted schedule diverges.**
    - Example: `timeout-bounded-poll.c -g` r2, "diverged at step 19: thread 1 is not runnable".
    - The original granted the timeout while replaying a prefix (`timeoutMayPass`: recorded event). A fresh
      `selectThread(want)` skips `want` because `check_action_enabled` is false, and grants only when nothing else
      can run.
    - A script step naming a TIMEOUT_WAIT thread could grant it.
12. **A -g `-b` cut-off execution replays one event short.** Examples are pass-o0-carried-local, pass-native-atomic
    and pass-indirectbr r2, with "ended (blocked) after 99 of its 100 steps". The original's exec 2 holds 100 events
    under `-b 100`; a fresh run cuts off at 99.
13. **Recorded outcomes are not checked.**
    - 11 of 139 pruned -g executions replay to completion. Example: `trust-rmw-block.c` r48 is recorded `pruned` and
      replays `complete`; the prune comes from TruSt's revisit-history check.
    - The run prints only "went on after its steps; trace hash not checked".
    - `# outcome:` is a comment. An `expect-outcome` directive would turn these into a clear "outcome differs:
      recorded pruned, got complete".
14. **Memory.**
    - The recorder keeps the whole script in memory: about 104 B per action, 104 MB for 1M actions.
    - A replay keeps the file text plus about 130 B per step.
    - `-m` bounds neither.
    - `collect-every-execution.c -x3 -m 1000 -f 10000` asserts RSS < 200 MB. Replayed with `--record`, it fails
      that assertion (buggy) after 1000001 of its 1000002 steps.
    - The script is written only when the execution ends. An execution whose process dies (the program's `exit()` in
      a thread or `_exit()`, which abort the run; `hand/ex.c`), or a `timeout -s KILL`, leaves no script. Those are
      often the interesting ones.
15. **Comments print raw stack addresses**, which move with the environment's length. A re-recorded script then
    differs textually from the original even though the hash, which normalizes the stack, matches. Examples:
    pass-alloca-init*, pass-sameptr-alloca, cond-local-twice. Print them the way the hash sees them.
16. **A -g `end stop` execution is counted as blocked** ("TruSt: blocked executions: 1").
17. **Doc §5 (-g script without -g) omits two cases.**
    - seq_cst: fuzzing's SC read filter rejects writes -g allows, so `trust-sc-search-limit.c` diverges with
      "candidates: 3.3".
    - Heap addresses from per-thread malloc arenas: `trust-many-threads.c` and `trust-na-write-moves.c` r1 follow
      every step but have a different hash.
18. **The doc does not say that a step carries no checked identity of its action** (see constraint 1). A missing
    "start" step shifts every later step, and that is detected only at the next step that names a choice.

## Constraints (no change asked for now)

1. **Steps are unchecked.** A step says only "thread T runs". Misalignment, such as a forgotten start, an RMW written
   as two steps, or a missing wake step, is caught only at the next choice token. An optional checked annotation per
   step would make LLM-written scripts fail loudly. It could be the action type, or `@file:line`, which the recorder
   already prints in the comment.
2. **Programs that are not closed do not replay**, as for step 1's seeds. Examples are seed-determinism,
   script-replay and aslr-reexec, which read pipes from child processes; the number of `read()` calls varies.
3. **Pruned -g executions depend on the exploration's history** (minor 13). They cannot all be reproduced alone.

## Sweep failures, classified

**Fuzz record → replay: 21 of 520 failed.**

| Count | Test | Cause |
|---|---|---|
| 3 | aslr-reexec, seed-determinism, script-replay | Not closed (constraint 2) |
| 3 | collect-every-execution | Memory (minor 14) |
| 2 | seed-options | Harness artifact: the option set itself carries `--seed`/`--exec` |
| 12 | pass-alloca-init*, pass-sameptr-alloca | Comment-only address diffs (minor 15) |

**-g record → -g replay: 29 of 800 failed.**

| Count | Test | Cause |
|---|---|---|
| 6 | pruned executions | Went on (minor 13) |
| 3 | pass-o0-carried-local, pass-native-atomic, pass-indirectbr | `-b` cut-off (minor 12) |
| 2 | rwlock-canonical-slot, trust-na-write-moves | Canonical ids (minor 10) |
| 1 | timeout-bounded-poll | Timeout grant (minor 11) |
| 2 | trust-sc-search-limit (`-S1`) | Pruned by the SC search limit; replay diverges with "candidates: " empty |
| 15 | cond-local-twice and others | Comment-only address diffs (minor 15) |
