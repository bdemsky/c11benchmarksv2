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

**There are two major findings, both on the same code path.** In randomized execution, `rf=plain:V` makes a read read a
*fabricated* write instead of diverging:
- when the location has no plain write of value V among the read's candidates; or
- after the step has diverged.

The result is an execution that C11 does not allow. A hand-written message-passing script hits a false assertion
with no divergence message. Recorded scripts never take this path in a harmful way, so recorder → replay is
unaffected. Hand-written scripts are the intended LLM use, though, and they hit it directly.

Everything else on the bar holds:
- **Regress:** 592/592.
- **-g counts:** identical on all 228 -g option sets. compare.py gives identical results.
- **Randomized execution traces:** identical to base under the same seed on all 179 closed option sets, plus 16 extra
  seed/-w/-T runs.
- **Throughput:** within noise.
- **Randomized execution record → replay:** reproduces every closed regress execution sampled (499/499 that are closed).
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
| Randomized execution trace hashes, base vs new, same seed, on every randomized execution EXPECT option set (185) | See below: 179 identical; the 6 that differ are not closed |
| Extra RNG-order runs (`-x200 -w2 --seed 0xabc`, `-x200 -T 3 --seed 0x5151`) on cas-fail-order, weak-cas-spurious, cond-no-steal, cond-condattr-clock, sem-sb, dl-barrier, atomic-wait-lost-wakeup, cxa-guard-throw | 16/16 identical, 200 executions each |
| `--record` does not perturb hashes (8 tests, -x30) or -g counts (6 tests) | Identical |
| Randomized execution record → replay → re-record (every randomized execution option set; per outcome the first 2 and the last script) | 499 OK out of 520. See "Sweep failures" |
| -g record → -g replay → re-record (every -g option set, same sampling) | 771 OK out of 800 |
| -g record → randomized execution replay (complete/buggy scripts, 481) | 198 match. The other divergences are primitives, mixed-size accesses, SC, pthread_exit and -G past-bug (all known out of scope or listed in doc §5), except minor 17 |
| Throughput (CPU time, base vs new) | No regression. Details below |
| Parser: missing file, directory, 30 malformed lines, binary data, CRLF, a 104 MB / 1M-step script | Errors are clear, with exit code 1, except minor 9. The 1M-step script parses and replays in 0.5 s |
| Hand-written scripts: same-value writes, T.k/val/plain naming, RMW, weak CAS (randomized execution and -g), notify/spurious edits, misaligned steps, end stop, --exec/--seed interplay | Majors 1-2 and minors 1-7 |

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
- `ChoiceState` (no vptr, plus 8 bytes of script state) has the size of the old `RandomScheduler` (vptr + vector + rng), so the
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
  randomized execution-only.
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
   - The §6 workflow ("delete the steps after the interesting point and add `end random` to randomly explore from there") with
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
    - seq_cst: randomized execution's SC read filter rejects writes -g allows, so `trust-sc-search-limit.c` diverges with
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

**Randomized execution record → replay: 21 of 520 failed.**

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

## Gate 11b (re-review of ed5947d against e8f76eb)

Reviewed `git diff e8f76eb ed5947d` in /home/bdemsky/mc/benchmarks/wt-hyb2 (libmodel up to date: `make -q` returned 0;
plugin lib-next/libCDSPass.so). Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate11b/
(`r.sh exe "opts"` runs with the real exit status; `u/` holds the hand-written scripts, `fd/`, `ex/` and `m/` the
probes, `rrf/` and `rrg/` the sweeps).

### Verdict

**The gate 11 majors are fixed.** M1 and M2 no longer reproduce. There are **two new majors**:
- B1 is a regression from writing the script as the run goes. A program that closes descriptors silently cuts the
  script short.
- B2 is a regression from "the script is the first execution's". With no `exec` line, a hand-written script runs 10
  executions and 9 of them follow no script.

Neither makes a single script step follow the wrong write. Both can make a user, or an LLM, take an unscripted
result for the script's.

| Check | Result |
|---|---|
| `test/regress/run.sh` (CDSPASS = lib-next) | **604 passed, 0 failed** |
| Randomized execution record → replay → re-record, every randomized execution option set | 515 OK out of 520. The rest are not closed (aslr-reexec, seed-determinism, script-replay; constraint 2) or harness artifacts (seed-options carries `--seed`/`--exec`). collect-every-execution and pass-alloca-init* now pass (minors 14 and 15) |
| -g record → -g replay → re-record | 785 OK out of 800. All 14 NOMATCH are the cases doc §4 lists: pruned (6), `-b` cut-off (3), canonical ids (2), timeout grant (1), SC limit (2). Each now exits 3. One NOREC is the refused `-g -m1` option set |
| Script continuation under `-x` | `-x5 --trace-hash --replay pre.scr` (`exec 3`): executions 4-7 have the hashes of the original session's 4-7 |
| `--record` memory (collect-every-execution `-x3 -m 1000 -f 10000`) | Max RSS 50 MB, down from failing at 200 MB. The replay of the 115 MB script: 247 MB, hash matches |
| Env-length change (extra 80-byte env var) on replay + re-record | pass-alloca-init and cond-local-twice re-record byte-identical |

### Gate 11 findings, rechecked

| Finding | Status |
|---|---|
| M1 (`hand/mp.scr`) | **Fixed.** Diverges: "no plain store of that value is a candidate (candidates: plain:0 2.3=1)", exit 3, no bug |
| M2 (`hand/mp3.scr`) | **Fixed.** 0 buggy executions in 60 seeds (`-x1 --seed s`). The fallback gets the real candidates. `hand/c.scr` diverges on both h1 and mp |
| m1 T.k doc / labels | **Fixed.** `[T.k]` in comments, `@T.k` on steps. tk records `2.7` for the store of 3; the doc defines k over actions |
| m2 ambiguous `val:` | **Fixed.** `hand/d.scr`: "val: is ambiguous, it matches 2.3 2.2 (name one)" |
| m3 `val:-1` | **Fixed** (`hand/neg1.scr` matches both the int and the char) |
| m4 messages | **Fixed.** The action, its label and the candidate values are given. "made no notify choice (no thread waited)" |
| m5 `--exec N --replay` | **Fixed** |
| m6 `exec` vs `-x` | **Fixed** when the script has an `exec` line ("execution 3 follows it, the next 99 run without it"). With no `exec` line, see B2 |
| m7 `cas-fail` on a weak CAS that reads a non-expected value | **Open** (not claimed). `hand/wc2.scr` is still accepted silently, exit 0 |
| m8 exit status, options | **Fixed** (see B3, B5 for the edges) |
| m9 parser | **Fixed:** directory, NUL, duplicate tokens, empty script, `epoch R`. Small leftovers in B7 |
| m10-m12, m16, m17 | Documented in §4/§5. The replay now exits 3 for each |
| m13 outcomes | **Fixed** (`expect-outcome`) |
| m14 memory | **Fixed** for the recorder. A replay still holds about 130 B/step (documented). The process-death case is fixed: `hand/ex` leaves the script up to the last step |
| m15 addresses | **Fixed** for main's stack and libmodel. Thread-stack and heap addresses stay raw (documented) |
| m18 / constraint 1 | `@T.k`, `@type` and `@file:line` checks added. A step with a check that only leaves a wait diverges ("thread 2 took no action (it only left a wait)") |

### Major findings

#### B1. A program that closes descriptors, or dup2s onto fd 900, silently truncates or redirects the recorded script; its replay then follows a prefix with no message

The Recorder now holds the script open on fd ≥ 900 for the whole execution, and `writeOut` ignores errors.

**Close-all case.** A program that closes "all other" descriptors during an execution loses the rest of the script:
- The loop in the test is `for (i = 10; i < 1024; i++) close(i)`, after its first atomic.
- The script ends after 2 steps, with no `expect-outcome` and no `expect-hash`.
- The record run prints nothing and exits 0.
- Replaying it prints "its 2 steps ran out; the controller chooses from here" only under `-v`, exits 0, and explores randomly the
  rest.

Reproducer (`fd/cf3.c`):

```
CL=1 C11TESTER="-x1 --record s.scr" ./cf3     # rc 0, s.scr = header + 2 steps
CL=1 C11TESTER="--replay s.scr" ./cf3         # rc 0, no message
```

**dup2 case.** `dup2(f, 900)` (`fd/cf2.c`, `DUP=1`) sends the rest of the script **into the program's own file**
(`prog.out` gets the step lines, then "PROG"). `s.scr` is cut short silently.

Before ed5947d the file was opened only at the end, so neither case happened.

**Fix.** Check the result of each write, and say so once if a write fails or is short. Before writing, check that the
fd is still the script: `fstat` dev/ino against the values at open. If it is not, reopen the path with `O_APPEND` on a
fresh high fd and report it. A truncated script could also end with an explicit marker, so its replay can tell.

**Side note: closing every descriptor hangs the run (not from this commit).** `closefrom(3)`, or `close` over 3..1023,
during an execution makes the run hang until the timeout. This happens without `--record` and on the base library
too (`fd/cf2.c`, `CF=1` / `CL=1`).

#### B2. A script with no `exec` line runs the default 10 executions; 9 follow nothing, and their bugs are reported with the script's run

`--replay` keeps `-x`'s default of 10. ed5947d applies the script to the first execution only, and prints "the next
N run without it" only when the script has an `exec` line.

Hand-written scripts, including the doc's §3.5 example, have no `exec` line. So:
- 9 random executions run silently;
- their bugs appear in the same output;
- the exit status reflects the script only.

Reproducer (`u/sb3.scr` on `u/sb.c`, store buffering with the assertion `!(r1==0 && r2==0)`). The script drives
r1 = 1, a bug-free execution, and follows every step:

```
C11TESTER="--replay sb3.scr" ./sb
  [BUG] Program has hit assertion in file sb.c at line 14     (execution 3)
  [BUG] ...                                                   (execution 5)
  Number of buggy executions: 2   Total executions: 10   rc=0
```

`u/tr6.scr` (Treiber, complete) shows the same: 7 "buggy" executions, rc 0. An LLM reads this as "my interleaving hits
the assertion".

Before ed5947d every execution followed the script.

**Fix (pick one):**
- with `--replay` and no explicit `-x`, default to one execution;
- or always print "execution 1 follows it, the next 9 run without it", and say so in §3.1/§3.5.

### Minor findings

1. **B3. Exit status 3 is not unique to scripts.**
   - An execution process that exits with status 3 is propagated as the run's status: "execution process N exited
     with status 3; run aborted". Examples are the program's `exit(3)` / `_exit(3)` in a thread.
   - This happens with and without `--replay` (`ex/ex3.c` `TEXIT=1`; gate 11's own `hand/ex` exits 3).
   - A script suite cannot tell it from a script failure.
   - Within the run itself, 3 does not leak: no Script controller means status 0. A forked native child's status does
     not reach the parent, and `fork_loop` requires the shared `failures` counter.
   - Fix: map aborted executions to a distinct status, or reserve another one for scripts.
2. **B4. `ulimit -n` below 900.**
   - `F_DUPFD_CLOEXEC, 900` fails, so the recorder keeps a low fd and every later program `open()` gets a number one
     higher than in the replay.
   - `fd/cf2.c` `FD=1` under `ulimit -n 256`: the record stores fd 6, the replay fd 5, giving "trace hash differs",
     exit 3. This is reported, not silent.
   - Fix: dup to the highest free fd below `RLIMIT_NOFILE`.
3. **B5. The options line is applied regardless of mode.**
   - A randomized execution script recorded with `-m` (`options -w 40 -m 50`) replayed with `-g` fails: "-g/-G cannot be combined with
     -m". The user gave no `-m`, and the message does not say it came from the script (`u/o1.scr`).
   - `-r` from a randomized execution script is applied silently under `-g`.
   - Apply randomized execution options only without `-g` and -g options only with it (as is already done for `-G`).
   - Smaller: the command line's `--seed` / `--epoch` override the script's silently. The banner shows the seed, but
     the options line warns for the same situation.
4. **B6. Hand-writing pitfalls in doc/scripts.md (from 10 scripts written from the doc alone: `u/sb1-3`, `mp1-2`,
   `tr1-7`).**
   - (a) **`@type` "as in the comments" is wrong for CAS/RMW.**
     - A recorded comment shows the second part's type: `rmw` for a successful CAS, `load` for a failed one.
     - The check requires `cas-read` / `rmw-read`.
     - Copying `@rmw` from the comment diverges with "is a cas-read, not a rmw" (`u/tr3.scr`).
     - Accept `rmw`/`load` on an RMW step, or print the read part's type in the comment.
   - (b) **The doc never says that non-atomic accesses are not steps.**
     - The `@type` list even includes `plain-store` and `init`, which a step can never be.
     - I wrote a step for `data = 42` (`u/mp1.scr`). It diverged on the next step, which is the check doing its job,
       but the doc invited the mistake.
   - (c) **`@file:line:col` copied from a comment fails for inlined code.** The position is
     `treiber.c:9:19 @[ treiber.c:24:42 ]` and `base[n]` is a space. `@treiber.c:9` works. Also, `start` and
     `pthread_create` have no position, so any `@file:line` on them diverges.
   - (d) **A bug before the last step exits 3.**
     - The doc's §3.5 example ends with "main returns".
     - On a program that asserts in main (sb.c), the assertion fires first: "ended (buggy) after 13 of its 14 steps",
       exit 3, although the script reproduced the bug.
     - Say so in §3.5, or do not count missing steps after a bug as a failure when `expect-outcome buggy` matches.
   - (e) **Under `-g`, a thread's end is two actions** (the done-word store, then `finish`). `@finish` there diverges
     with "is a store, not a finish" (`u/mp2.scr -g`). §4 should say so for hand-written -g scripts.
   - (f) **The mode warning is misleading for hand-written scripts.** A script with no `mode` line run with `-g` says
     "was recorded without -g".
   - (g) **"unknown action type" does not list the valid types.**
5. **B7. Parser leftovers.**
   - `@:` and `@mp.c:` (empty line) parse, then diverge.
   - On the options line:
     - "option 5 cannot be in its options line" for `-x 5` (it prints `argv[optind-1]`, the argument);
     - "option -w cannot be in its options line" for a missing argument;
     - `-w abc` is accepted as 0;
     - `-g` is silently ignored;
     - a repeated option is accepted.
6. **B8. Recording cost.**
   - Writing each line with its own write(2) makes `--record` 3.4x slower on collect-every-execution:
     1.07 s → 3.6 s, 0.5 s of it sys.
   - Not compared against e8f76eb's recorder.
   - Batching lines, flushed at least every few ms and at the end, keeps most of the crash safety.
7. **Gate 11 minor 7 is still open** (`cas-fail` on a weak CAS that reads a non-expected value; `hand/wc2.scr`).

### Answers to the specific questions

- **Silent wrong execution?**
  - None from a step itself in what I tried:
    - wrong `plain:`/`val:`/`T.k`, an inconsistent named write, ambiguous `val:`;
    - misalignment with checks: a two-step CAS, a missing start, a wake step with `@`, a wrong type, a wrong k.
    - All of these diverge and exit 3.
  - Still silent by design:
    - a step without `rf=` (the controller chooses);
    - a step without checks that names a write that happens to be a candidate.
  - Around the script: B1 and B2.
  - In theory, the `plain:V` all-inconsistent path can still fabricate a read from the current contents. That needs
    every atomic candidate to be inconsistent while a plain candidate is consistent; I could not construct such a case.
- **`@T.k` on the forced half of an RMW, or on a step with no action.**
  - The forced half shares the read part's k (`note` keeps the sequence number). It is never a step, so a script
    that writes it as one fails at the next check (`u/tr2.scr`: "is a load, not a store").
  - A check on a "leaves its wait" step diverges (`tk/t2.scr`).
  - The type check uses the read part (B6a).
- **Exit 3 leaking.** Only through the program's own status 3 (B3). Not in non-replay runs otherwise, and not from
  forked children.
- **fd 900.**
  - Close-all and dup2: B1.
  - `ulimit -n` < 900: B4.
  - Closing every fd from 3 hangs the run with or without the recorder (side note under B1).
- **Options line.**
  - Applied silently when the command line does not give the option. A differing command-line value warns.
  - With `--exec`: `--exec` wins over `exec`; `-x` gives exec, exec+1, ... It combines correctly with step 1's
    `--seed`/`--epoch`: the continuation matches the original session's hashes.
  - B5 is the mode mix-up.
- **StepNames pruning under -m.** Safe. Unfreed writes stay in `action_trace`, so a write that is still readable has
  a sequence number ≥ the oldest kept action.
  - `m/lw.c` with `-m 100 -f 50`, 6 seeds: reads of a write made 3000 actions earlier (`rf=2.2`) and of old z writes
    (`rf=2.17`) are named correctly.
  - Every replay's hash matches.

## Gate 11c (re-review of 72a6bb2 against ed5947d)

Reviewed `git diff ed5947d 72a6bb2` in /home/bdemsky/mc/benchmarks/wt-hyb2. libmodel was up to date (`make -q` returned 0),
with the plugin lib-next/libCDSPass.so. For comparisons, ed5947d was built from `git archive` in the scratch directory
`base/` (the worktree was not touched). Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate11c/
(`r.sh exe "opts"` runs against the worktree's libmodel, `rb.sh` against ed5947d's).

### Verdict

**B1-B8 and gate 11 minor 7 are fixed.** **One new major (C1):**
- A thread that ends the process with status 0 (`exit(0)` or `_exit(0)`) loses up to 64 KB of the script, without
  a marker.
- A small program loses the whole script.
- The replay follows what is left of the script and then explores randomly, saying nothing unless `-v` is given.
- ed5947d wrote every line. doc §2 promises this exact case (`_exit` in a thread).

The memcpy avoidance is incomplete (C2). The regression suite passes 612/612.

| Check | Result |
|---|---|
| `test/regress/run.sh` (CDSPASS = lib-next) | **612 passed, 0 failed** |
| 64 KB chunking: 20000-step scripts, `-x3 --record big%d.scr` (1.8 MB each) | Each thread's k is consecutive (no torn or duplicated step); every line is whole; each replay's hash matches |
| Process death in the middle of a chunk: SIGKILL, SIGSEGV, abort, `_exit(3)` | The parent appends the rest; steps are consecutive up to the death; there is a `# ... ends early` comment. With `-x6 %d` and a death in execution 2, 3 or 5, the earlier scripts are complete and the dying execution's script ends with the comment |
| `-x2`/`-x3` with `%d` | Each execution goes to its own file. Without `%d`, the last execution overwrites the file, as documented |
| chdir after the model starts | The script stays in the starting directory |
| Read-only directory / `/dev/full` | `script failed: cannot create ... Permission denied` / `cannot write ... No space left on device`, once; the later executions run; rc 3 |
| Program fork children (`_exit`, `exit(0)`, an atomic store in the child) | The scripts are unaffected and the replays match |
| B8 cost, collect-every-execution `-x3 -m 1000 -f 10000` | Without `--record`: 1.06 s. With `--record`: ed5947d 3.59 s (0.48 s sys), 72a6bb2 1.94 s (0.11 s sys). Max RSS 50 MB |

### Gate 11b findings, rechecked

| Finding | Status |
|---|---|
| B1 (`fd/cf3` CL=1; `fd/cf2` DUP=1) | **Fixed.** The script is complete and the replay's hash matches. With `dup2` onto 900, `prog.out` holds only "PROG" |
| B2 (`u/sb3.scr`, `u/tr6.scr`) | **Fixed.** One execution: "execution 1 follows it (the only execution)". With `-x5`, "the next 4 run without it", and a separate `script execution: ok` line |
| B3 | **Fixed** by `--script-exit=N`. The program's own status 3 gives "run aborted" and no `script failed` line, so the two can be told apart. See C5 for a bad value |
| B4 (`ulimit -n 256`, `fd/cf2` FD=1) | **Fixed** (no recorder descriptor). The replay's hash matches |
| B5 (`u/o1-o3`, `orr`, `ob`) | **Fixed.** "its options -w -m are for runs without -g; skipped". The options of the run's own mode apply. `--seed` and `--epoch` now warn |
| B6a `@rmw` | **Fixed.** Comments show `cas-read` / `rmw-read`. `@rmw` is a parse error that names the read part's types (`u/tr3.scr`) |
| B6b non-atomic steps | **Fixed.** `@plain-store` gives "never a step's action (non-atomic accesses ... are no steps)" |
| B6c inlined `@file:line` | **Fixed.** Any location in the inline chain matches, and so does `file:line` against `file:line:col`. A step with no position gives "has no source position" |
| B6d bug before the last step | **Fixed** by `expect-outcome buggy` (`u/sb1.scr` exits 0). See C3 for how broad the rule is |
| B6e `-g` finish is two actions | Documented (§4). `u/mp2.scr -g` still diverges, with a clear message |
| B6f mode warning without a mode line | **Fixed** (`hasMode`) |
| B6g list of types | **Fixed.** The message lists every step type |
| B7 parser | **Fixed:** `@:`, `@mp.c:`, `@mp.c:0`, `:x`, `:3:`, `:3:4:5`, `-x 5`, missing value, `-w abc`, `-g`, repeated option, `-b` beyond int. Leftovers in C6 |
| B8 | **Improved:** the recording overhead fell from 3.4x to 1.8x |
| Gate 11 minor 7 (`gate11/hand/wc2.scr`) | **Fixed.** "cas-fail, but the CAS reads 5, not its expected 0 (it fails anyway: drop cas-fail)", rc 3, both modes. `cas-fail` on a strong CAS diverges ("made no cas-fail choice") |

### Major findings

#### C1. A thread's `exit(0)` / `_exit(0)` during a recorded execution loses the buffered script (up to 64 KB, or all of it), with no marker; the replay follows what is left without a message

`fork_loop` (snapshot.cc) calls `recorder->abandon()` only when the execution's process was signalled or exited with a
non-zero status. A status-0 exit that did not roll back takes `_Exit(EXIT_SUCCESS)`, and the buffer is lost.

- **Small program:** the script is 0 bytes. The replay prints "script a2.scr has no steps", runs an unscripted
  execution, prints `script execution: ok`, rc 0.
- **Larger program:** the script ends at the last 64 KB boundary, with no `expect-outcome` and no marker.
  - `x0/b.scr` has 2914 lines; ed5947d's `x0/bb.scr` has 3011, every step.
  - The replay prints `script execution: ok`, rc 0.
  - "its 2906 steps ran out; the controller chooses from here" appears only under `-v`.
- doc §2 says the parent appends the buffer when "the program calls `_exit` in a thread". It does so only for a
  non-zero status.

Reproducer (`x0/ex0.c`; thread 2 makes N relaxed stores, then calls `_exit(0)` if EX0 is set):

```
EX0=1        r.sh ./ex0 "-x1 --record a.scr"     # rc 0, a.scr is 0 bytes
EX0=1 N=3000 r.sh ./ex0 "-x1 --record b.scr"     # rc 0, b.scr cut at 262309 bytes (4 chunks), no marker
N=3000       r.sh ./ex0 "--replay b.scr"         # "script execution: ok", rc 0
EX0=1 N=3000 rb.sh ./ex0 "-x1 --record bb.scr"   # ed5947d: all 3011 lines
```

`exit(0)` in a thread (EXIT0=1) behaves the same.

**Pre-existing, related constraint.** A thread's `exit(0)` / `_exit(0)` silently ends the whole run, with no summary
and rc 0, with or without `--record`, on both libraries. The remaining executions never run.

**Fix.**
- In `fork_loop`, call `recorder->abandon("exited with status 0")` on the status-0 path too. It is a no-op when the
  execution ended normally, because `endExecution` clears `active`.
- The "run ended without rolling back" case with status 0 deserves a "run aborted" line of its own.
- A script that ends with the abandon marker, or with no `expect-outcome`, could make "steps ran out" visible
  without `-v`.

### Minor findings

1. **C2. The memcpy avoidance does not cover `model_realloc`.**
   - `PVec::reserve` → `model_realloc` → dlmalloc's `mspace_realloc` calls `memcpy` through the PLT, which binds to
     the program's own `memcpy`. gdb: `own.c:9 ← mspace_realloc ← PVec<char>::reserve ← PVec::append ←
     TextBuf::addbuf ← Recorder::flushLine`, and also `SnapVector::resize` and `TrustDriver::beginAction`
     (pre-existing).
   - `mc/own2.c` defines a plain byte-loop `memcpy`:
     - every record → replay fails with "trace hash differs", rc 3, in both randomized execution and `-g`;
     - the recorded hash differs from the same seed and epoch run without `--record` (9391... vs 5ea0...), so
       recording perturbs the execution.
   - `mc/own.c` has a memcpy with a side effect (a counter in a program global):
     - `--record` reports a false "Race detected" whose stack is inside the recorder;
     - plain `-g -x1`, without scripts, reports a false `[BUG] Data race`, through `TrustDriver::beginAction` →
       `mspace_realloc`. ed5947d does the same.
   - The extra strlen calls seen when recording come from the race report's backtrace (libgcc), a consequence of
     the race.
   - ed5947d was much worse (21 race reports). The claim "memcpy avoided in library code" holds only for the
     direct calls.
   - **Fix:** build malloc.c with `memcpy` → `real_memcpy` (or `__builtin_memcpy` with `-fno-builtin` off and no
     PLT), or link libmodel with `-Bsymbolic-functions` / give it a hidden alias.
2. **C3. `expect-outcome buggy` accepts any bug at any step.**
   - Reproducer: `ab/b.scr` on `ab/ab.c`. The script means bug B (line 18), but a wrong `rf=` on step 6 makes bug
     A fire (line 14).
   - The replay prints "the bug ended the execution at step 6 of its 11 (line 10 is next), as the script expects",
     `script execution: buggy`, rc 0.
   - The assertion text is printed, so this is not silent, but the verdict says "as expected".
   - Even 0 followed steps passes.
   - Suggest `expect-bug FILE:LINE` (or an assertion substring), or treat steps left over after a bug as expected
     only when the remaining steps are the ending steps of threads that cannot run anymore (joins/finish).
3. **C4. A relative `--record`/`--replay` path is resolved at the model's start (the program's first atomic or
   pthread call), not at process start.** A `chdir` in main before the first atomic puts `r1.scr` in the new
   directory (`cd/cdp`, `CD=sub`). doc §2 says "the directory the run started in".
4. **C5. A bad `--script-exit` value (0, 300) prints the usage and exits 0.** Every bad option does; `print_usage`
   ends with `exit(EXIT_SUCCESS)`; this is pre-existing. A test suite that passes `--script-exit=0` runs nothing and
   "passes". Exit `EXIT_FAILURE` on option errors.
5. **C6. Parser and option leftovers.**
   - `options -w -5` is accepted: `parse_u64` is run after stripping a leading `-`.
   - `options -w 5 extra` is accepted: getopt leaves non-options.
   - `options --seed 3` says "option -s cannot be ...".
   - `@src/mp.c:12` parses but can never match, because positions have no directories.
   - A 0-byte script replays with only "has no steps", rc 0. The doc's list of bad scripts does not include it.
6. **C7. Path truncation.**
   - `cur[1024]` and `snprintf_` truncate silently. A 1018-character directory + `/run%d.scr` creates a file `run1`,
     with no message (`lp/...`). ed5947d's `p[1024]` did the same.
   - If `getcwd` fails (cwd longer than 1024, or deleted), the path silently stays relative.
7. **C8. Small windows in the parent-side append.**
   - If the execution's process dies between `write` and `buf.clear()` in `flushBuf`, the parent appends the chunk
     again. This needs a signal arriving at that point, e.g. the program's own `alarm`, which randomized execution re-arms per
     execution.
   - If it dies inside `PVec::reserve`'s `model_realloc`, the parent's `abandon` works on a shared mspace that is in
     an inconsistent state.
   - Neither was reproduced. Clearing the buffer before writing, plus a length field the parent checks, would close
     the first.
8. **C9. Message consistency.**
   - A diverge message describes a strong CAS's action as `[3.2] rmw ...`, while comments and `@type` use `cas-read`.
   - A diverged replay still prints `script execution: ok` under `script failed: diverged`. This is documented as
     the execution's own outcome, but it reads as a contradiction.
   - The `cas-fail` divergence's action text omits "read 5".
10. **C10. `end stop` does not stop exactly at a divergence** (found in the LLM round; confirmed).
    - When a step names a choice its action cannot make (`cas-fail` on a fence), the action runs, "the execution
      stops (end stop)" is printed, and then **one more action runs with a random choice**.
    - Seeds 1-3 of `llm/neg/extra_action_after_stop.scr` give 2 different trace hashes (a3c3..., 6892...) with 15
      actions, for a divergence at step 14.
    - For an `rf=` divergence, the diverging read itself completes with the controller's choice.
    - It is reported (rc 3), so it is not silent.
    - Fix: stop before the action that follows the diverging one, or document it.
11. **C11. The recording of a stopped replay cannot be replayed.**
    - `--replay stop_early.scr --record x.rec` writes `end random` with `expect-outcome incomplete` and the hash.
    - Replaying `x.rec` fails with "outcome differs: complete" and "went on after its steps", rc 3
      (`llm/neg/stop_early.rec`).
    - Fix: record `end stop` when the script stopped the execution.

### LLM usability (5 new scripts from doc/scripts.md alone; seqlock with the release fence after the odd seq store removed)

Files: `llm/prog.c` (bug), `llm/prog_fixed.c`, `llm/s1..s5*.scr`, about 25 negative scripts in `llm/neg/`. The
tester read only the doc, `--help` and recorded scripts.

**Results**
- Randomized execution found the bug in 19 of 200 executions. `--replay run15.scr` reproduces it, and the hash matches.
- s1 (hand-written bug, full checks, `end stop`, `expect-outcome buggy`): rc 0, buggy, followed exactly.
  - Against `prog_fixed` it diverges with rc 3.
- s2 (hand-written bug-free): ok.
- s3 (recorded bug-free `run1.scr`): **a single `rf=2.6` → `rf=plain:0` edit reached the bug on the first correct
  attempt.**
- s4 (torn read, then retry, with `@file:line:col` and `expect-hash`): hash matches, also under `-x5`.
- s5 (prefix + `end random`): 8 of 30 seeds buggy.
- Each replay was re-recorded and compared step by step with its script, and all matched. **No silent wrong replay
  was found.** Every bad step among the 25 negatives diverged, with rc 3 and a clear message.

**Friction** (besides C10 and C11):
- (a) §4 says a randomized execution script's single `finish` diverges under `-g`. A recorded script carries only `@T.k`, and the
  done-word store has the same label, so the check passes. The run fails later at the join, with "thread 1 is not
  runnable" and no "(runnable: ...)" list (`-g --replay run1.scr`).
- (b) §3.2 does not say that `val:0` matches the initial value.
- (c) The doc does not say that a script may break randomized execution's scheduling heuristics; §3.5 does so silently.
- (d) `@prog.c` without `:line` gives "two @type checks in one step".
- (e) `@prog.c:024` / `:0x12` never match: positions are compared as text, although §3 says numbers may be hex.
- (f) There is no non-`-v` line when `end random` takes over because the steps ran out (`end stop` has one). Same root
  as C1's silence.
- (g) `--exec` overriding the script's `exec` prints no note, while `--seed` does.
- (h) Say plainly that a buggy scripted execution exits 0 unless the script has `expect-outcome`.
- (i) There is no way to say "this interleaving must now be impossible": a divergence after a fix looks the same as a
  broken script.
- (j) Smaller points:
  - the type list names types the doc never mentions;
  - the action count after a divergence is one more than the step number (C10);
  - the "execution 1 hash" line is missing when a bug ends the execution early.

**What worked well:** recorded comments make editing easy; the candidate lists in divergence messages; the split
between status 1 (bad script) and 3 (failed script); `@T.k` catching misalignment.

### Answers to the specific questions

- **Parent-side append:** it works for signals and non-zero exits (all ten probes), but not for a status-0 exit
  (C1). The theoretical windows are in C8.
- **64 KB chunking:** no torn steps and no duplicated text (20000-step and crash-mid-chunk probes).
- **Relative `--record` with chdir:** correct once the model has started. A chdir before the first atomic moves it
  (C4).
- **Read-only or full disk:** reported once; rc 3; later executions run.
- **`-x` with `--record`:** `%d` files are each correct. Without `%d` the file holds the last execution, as
  documented.
- **Program fork children:** no effect on the scripts.
- **memcpy avoidance:** incomplete (C2).
- **`PVec::append` in -g:** correct (run.sh and the -g record → replay probes). Its `reserve` still goes through
  dlmalloc's memcpy (C2).
- **Silent wrong replay:** only C1 (recording side, then a silent run-out). C3 is near-silent: the wrong bug is
  accepted as expected. Nothing else from the steps themselves, in this round or in the LLM round.
