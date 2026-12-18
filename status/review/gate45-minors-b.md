# Gate 45: minors batch B (runtime minors-b e3861c0 vs next 7ee410a; pass minors-b-pass vs e0dc773)

Verdict: **no majors.**  Seven minors and three constraints, listed below.  Logs are in
`logs/gate45/`.

## Runs

| run | result |
|---|---|
| test/regress/run.sh, full, CDSPASS=lib-next's plugin | 1618 passed, 0 failed |
| test/hybrid/fork-replay.sh (lib-next plugin) | 52 passed, 0 failed |
| test/trust/window-scripts.sh (lib-next plugin) | 53 passed, 0 failed |
| c11tester-llvm test/warn.sh (new plugin) | 4 passed, 0 failed |
| GenMC corpus (gate44's 427 files) plus 38 regress programs; lib-next (7ee410a) vs wt-minors-b on the same binary; `-g -v1 -M genmc` counts, `--seed 3 -x 20 --trace-hash`, `--seed 5 -x 20 --trace-hash -m 2 -f 1` (`logs/gate45/corpus/`, gate44's gc.sh) | 0 real DIFF: SAME 391 fz, 391 fzm, 359 g; 54 NOBUILD, 19/19/52 EMPTY (timeouts), all identical on both builds; 1 fz/fzm DIFF on virtual-clock-hb.c that is run-to-run noise (see 5) |

## 1. Option parsing (7178a15): no valid real-world use is refused

- **Sources checked.** I collected every `C11TESTER=` string, 161 distinct ones, from scripts/*/, harness/,
  status/, logs/, docs and the runtime's own test/doc/python trees.  I also checked
  c11concurrency-benchmarks/test.sh and the strings that python/c11t builds: program.run_random, session.py,
  server.py (`--seed=0x..`, `--epoch=A:B`, `--keep-states=%d`, `--session-idle=%d`,
  `--conflicts=PATH,sample:N`), choice-check.py and window-oracle.py.
- **Old vs new on 111 strings.** I ran each string on a small program with lib-next and with wt-minors-b, using
  the harness strings with their variables filled in and the edge cases below (`scratchpad/gate45/runopts.sh`).
  - **Same result, accepted:**
    - every harness and doc string, including leading, trailing and double blanks and tab separators;
    - repeated options (`-x2 -x3`: the last one wins, as before);
    - `--opt=value` and `--opt value`, and `-x 010` (ten);
    - `--seed=0xb377695cc7e292e4`, upper-case hex, `--seed 18446744073709551615`;
    - `--epoch 1765432100:0x10` and `--epoch=12`;
    - `-w 0`, `-S 0`, `-m 0`, `-v0`, `--keep-states=0`, `--session-idle=0`, `--window=0`, `--window-budget=0`,
      `-b 2147483647`.
  - **Refused now, accepted before:**
    - `-x0`, `-x -1`, `-x 1e6`, and `-x` above INT_MAX;
    - `-b 0`, `-T 0`, `-W -1`, `-w -1`, `--validate-sc=0` and `--validate-sc=-1`;
    - `-v 2` (a detached optional value);
    - `--conflicts map.json` (detached);
    - stray words such as `pad1`, `--`-separated words, and a lone `-`.

    None of these appears in any harness, log, status note or tool.  The only nearby hits are a prose message in
    conflicts.cc ("C11TESTER='--conflicts ...'") and the stale `PAD="pad1 ... "` hint in
    scripts/tracy/triage/run.sh (minor m1).  Before, each of these either did nothing or was silently clamped
    or ignored, so refusing them is the intended change.  No doc uses `1e6` or `10^7` as an option value; the
    `10^n` forms in doc/windows.md are prose.
- **Saved scripts' options lines.** Every distinct `options` line in the 72k `.scr`/`.session` files on disk
  (`-G --prim=event`, `--prim=event`, `... --cond-sync`, `-G`, `-M genmc`, `-w N`, `-B N`, `-m/-f`, `-r`, `-b N`)
  replays with the same status and messages on old and new libmodel, in randomized execution and in -g (a recorded script
  with the line spliced in).  The ones that differ are:
  - `-W -1`, `-b 0` and `-S -5`: the old recorder could have written these only after a user gave the same
    nonsense values (constraint C1);
  - `-w 3 extra`: the stray word is now refused;
  - `--random-sc=c11`: newly accepted.
- **Session files' options lines** go through the same parser with script=false.  The only lines on disk are
  `-w 2` and `--prim=event`, and both are fine.

## 2. Env guard slot (e467b5f): the dummy is visible but harmless

`_C11T=____...` stays in the program's environment for the whole run.  `getenv("_C11T")` finds it, `environ`
has one more entry than natively, and children inherit it, the uninstrumented ones (`env`, shells) too.  I
checked a fork/exec chain four generations deep (`scratchpad/gate45/envx.c`, `env -i` with 4 variables):

- next: 4 entries in every generation;
- minors-b: 5 entries with one `_C11T` in every generation.

The variable does not pile up, because a child inherits ADDR_NO_RANDOMIZE and does not re-exec.  It would
grow by one entry per generation only for a child exec'd with ASLR switched back on or with an explicit fresh
environment that lacks it, which is a contrived case.

Trace hashes change only for a program that reads its environment, and they stay deterministic: the dummy's
length depends only on the length of the comm name.  I found no harness that compares environments.  This is
constraint C2 plus minor m2 (undocumented).

## 3. `end stop` (94f48b1): only diverging runs change

`st->stop` is set only by `hand_over` (a divergence or "not runnable" with `end stop`) and by `exhausted()`'s
too-long and cut-off paths.  The new early returns trigger only when `advance()`'s `checkUnused` diverged with
`end stop`.  A script that does not diverge runs exactly as before.

- `pickThread` returning -1 was already handled by both callers in schedule.cc.
- `wake_scripted_sleeper` removes the sleeper before `nextThread` returns NULL, but the execution is ending
  at that point.
- In the -g path, `trust->selectThread(want)` has already run before the NULL return.  The pre-existing
  "not runnable" path did the same, so nothing new is exposed.

fork-replay (52) and window-scripts (53) are clean, and the regress script tests pass.

## 4. Pass changes

- **createsThread (06e28cc).** The libstdc++ (GCC 15 headers) manglings I saw with clang-21 at -O0 are:
  - `_ZNSt6threadC2IRFvvEJEvEEOT_DpOT0_` and `_ZNSt7jthreadC2IRFvSt10stop_tokeniEJiEvEEOT_DpOT0_`, which match
    C2I;
  - the move constructor `_ZNSt6threadC2EOS_`, which is now excluded, as intended;
  - `_ZNSt6thread15_M_start_thread...` at -O1, which is still matched.

  libc++'s `std::__1::thread` (`_ZNSt3__16threadC2I...`) and `std::__1::jthread` were never matched, before
  or now, so this is not a regression (minor m3).  libc++ is not installed here, so I could not compile
  against it.
- **Flags warning (6924a09).** No warning in the regress pass-asm-* tests (warn.sh: 4/4).  A grep of
  benchmarks/src for asm statements whose *first* instruction reads flags finds only:
  - PTX `setmaxnreg`, SPARC `sethi` and AArch64 `setffr` (not x86, so never compiled with X86 set);
  - the i386-only `pushf` blocks in cpuid.h and in lzma's CpuArch.c.

  blink's `pushfq` and linux_syscall_support's `jecxz` are not first instructions.  So the warning is not
  noisy on real code here.  It does have two false-positive classes (minor m4): `pushf`/`pushfq` used to
  read IF/ID (e.g. an irq-flags save, `pushfq; popq %0`) and `jrcxz`/`jecxz`/`jcxz`, which read rcx and not
  the flags.  Both warn on a test file (`scratchpad/gate45/fl.c`).

## 5. Semantics

- **Corpus plus regress sample (465 programs).** The `-g` counts are the same for every program that finishes
  (359), and so are fixed-seed randomized execution's trace hashes and counts, with and without `-m 2 -f 1` (391 each).
- **The one DIFF is not a regression.** It is test/regress/virtual-clock-hb.c.  That program stores
  `clock_gettime` values with no `--epoch`, so its trace hash changes from run to run *on the same libmodel*:
  two runs on lib-next gave 5aca3856... and de96124c...  The action counts (500008/500013) are the same on
  both builds.
- **Full regress run with lib-next's plugin:** 1618/0, matching the author's result.

## Majors

None.

## Minors (one line each)

- m1: scripts/tracy/triage/run.sh and gdbrun.sh still advertise `PAD="pad1 ... "`; with minors-b a PAD now
  makes the run exit 1 ("'pad1' is not an option").  Drop the PAD hint (run_capture.sh already says the
  padding is gone).
- m2: the `_C11T=___` variable is documented nowhere (README or doc).  Also consider dropping inherited
  `_C11T=` entries from `newenv` before re-exec, so a re-exec'd child never carries two.
- m3: createsThread does not know libc++'s `_ZNSt3__16threadC[12]I` / `_ZNSt3__17jthreadC[12]I`
  (pre-existing; relevant to libc++ builds such as YugabyteDB's waitfor-libcxx).
- m4: asmReadsFlags false positives: `jcxz`/`jecxz`/`jrcxz` (not flags), and `pushf*` used to read IF/ID.
- m5: the `-h` usage prints the `--window-threads=T,T` line twice (main.cc: the line was copied into the
  new model_print chunk without being removed from the old one).
- m6: the stray-word message is misleading for `--` (`-x2 -- -v1` says "'-v1' is not an option (an optional
  value is attached ...)").
- m7: the flags warning goes to errs() unconditionally (with `-cds-asm-warn=false` as the only off switch);
  `-w` / `-Wno-everything` do not silence it, as with the pass's existing asm warnings.

## Constraints

- C1: a script or session file whose options line holds a value the new ranges refuse is now rejected with
  exit 1.  Examples are `-b 0`, `-S -5` and `-W -1`; the old recorder could write such lines only after the
  user passed these values.
- C2: under the ASLR re-exec (the default), the program and its children see one extra environment variable,
  `_C11T=___...`; with `--keep-aslr` or with ASLR already off they do not.  A program that dumps or compares
  its environment differs from its native run.
- C3: scripts recorded with `--random-sc=c11` now carry it in their options line, and older libmodels (next
  7ee410a and earlier) refuse such a script ("cannot be in its options line").
