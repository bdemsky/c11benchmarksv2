# Gate 48: minors batch D (scripts and identities)

Diff: wt-minors-d, `git diff ab0e17f..minors-d` (15549b9). Baseline: lib-next (= next ab0e17f).
Logs: /home/bdemsky/mc/benchmarks/logs/gate48/. Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate48/.

**Verdict:** one major (1890e9a: the cost of the new prefix check). Everything else passes or is minor.

## Suites (minors-d, CDSPASS=lib-next's)
- regress (run.sh, full): 1671 passed, 0 failed.
- fork-replay.sh: 56 passed. window-scripts.sh: 53 passed.
- store-verdicts.py: ok. persist.py: ok. persist.py -k half_close: 10/10.
- Window oracles, default / --park / --fork-replay / --threads / --fd: the logs are byte-identical between lib-next and minors-d.
  - Windows checked: 204 / 331 / 204 (2085 scripts identical) / 301 / 90.
  - 0 refused as uncertified on both libs.

## Major

### M1 (1890e9a): `sc_prefix_linearizable` is far too slow and too large below its 20000 cap. Near the cap it kills the run.

**Cause.** The check is the --validate-sc SCCheck run with setCut on the whole trace.
- SCCheck uses n×n bit matrices: hb, hbq, scbStatic, co and result, plus scb and eco in pscAcyclic, plus a 50 MB copy of co at every search depth.
- Its closures are cubic.
- The cap is n ≤ 20000 memory events. --validate-sc's own default cap is 2000.
- It runs whenever the prefix has any SC access or fence. That includes every default-ordered `std::atomic` / `atomic_store` / `atomic_load`.
- It runs at every first adoption, so it is paid by every window a session opens.
- With -m it is skipped (traceminsize).

**Reproducer.** Scratch `scale/sc.c`: 2 threads, 8 `atomic_int`s, N iterations of seq_cst store x[i] then load x[i+1]. NN=N in the environment.

```
NN=N LD_LIBRARY_PATH=LIB C11TESTER="-x 1 --seed 3 --window $((4*N-10)) --window-budget 3" ./sc
```

| prefix events | lib-next | minors-d |
|---|---|---|
| ~1000 | 0.04 s | 0.56 s |
| ~4000 | 0.05 s | 1.8 s |
| ~6000 | – | 6.3 s, 269 MB RSS |
| ~10000 | 0.08 s | 36 s |
| 19599 | 0.13 s | 8 min 44 s, 5.5 GB RSS, then the run aborts |

The 19599-event run ended with:

```
C11Tester: out of memory for the model's snapshotted heap (383454724 more bytes) ...
execution process ... exited with status 1; run aborted
```

So the window never opens: the whole run dies, where lib-next opened it in 0.13 s. The log is logs/gate48/scale-4900.log, and scale-1500.log is the 6000-event run.

For agents this is the UX regression the gate worried about. It is a hang-then-crash, not a refusal: no wrong refusal was found (below).

**Possible fixes:**
- Lower the cap to around 2000, as --validate-sc does, and say "not checked (over N events)" above it.
- Or count only SC events and their po/rf neighbourhoods.
- Or run the check only when the cheap evidence for gate 16 m1 is there: lazy mo left a backward pair unordered. scorder could count that.

The check also needs a memory bound that cannot abort the run. Over-budget or give-up should mean "open, not verified", not a dead execution process.

## Wrong refusals: none found
- The oracles above show no change.
- I ran a random-prefix sweep over 272 GenMC tests (litmus, synthetic, data-structures, saver, infr, lapor, weard, ipr, sr; variant 0) plus test/trust/window. Grid: seeds 1–2 × --exec 1, 9, 30 × --window 5, 12, 25.
  - minors-d opened 2092 windows. None was refused with the new "SC check" text. The other 2804 runs had no window, because the program was shorter than the cut.
  - Rerun with `--random-sc=c11`: again 2092 opened and 0 newly refused.
- The new refusal is reachable only through window-psc-linearization.c, the gate 16 m1 case.

## Identities, stores and scripts (no major)
- **Cross-version store.** I saved scenes, window results and bugs with lib-next in three programs, then ran map check with minors-d:
  - trap: assert;
  - hrace: a race on heap memory, whose group bug_id is `Data race @ heap(main/pa@hrace.c:25#0:pa#1) ...`;
  - cv: condvar plus assert.

  All scenes came out `exact`, all results `same` (same bug identities and group keys), and all bugs `exact` via their scripts. Scratch: store/xver.py.
- **Old scripts.** I replayed the 369 `.scr` and `.session` files under logs/ (from older libmodels) with both libs.
  - Exit statuses were identical.
  - After normalizing location names (address → symbol), the "hint:" prefix and session dir/ms, the output was the same, except bad.scr (no seed line, so a random seed).
  - Old files parse the same: a `requires` line is never present in them, and an unknown word errors as before, only at the end.
- A `requires X` naming an unknown word is reported as "a newer libmodel wrote it", for an unknown choice in any position on a step line.

## Minors
- m1 (scorder.cc, `sc_prefix_linearizable`): sc_reinit_plain (a full trace walk plus a quadratic loop over seq-0 plain writes) and the counting walk both run before the cap test. Test `n > cap` first: the 10^7-without-(-m) prefix pays two full walks per window.
- m2 (trust.cc): the new check, like sc_certified, also refuses with `--window-no-cut`. That window does not assume the S-cut, so a refusal there is unnecessary. It is a testing option only.
- m3 (script.cc, `expect-bug`):
  - The recorder writes the raw bug message, e.g. `Data race @ address 0x555555558064 ...`, not bug_ident's name. A rebuild that moves the global fails with "the bug differs" (seen on scratch race/r2).
  - The trace hash fails there too, so this is no new failure class, but the name would be robust.
  - Also, `#` and tabs in a message are turned into spaces, so strstr against the raw message cannot match a message that contains `#` or a tab. That is untested: I found no such bug text.
- m4 (sessionserver.cc, 2aec095):
  - Only the first buffered line of a fully closed client runs. Its reply's send gets EPIPE, and reply() then drops the client and the remaining lines. With `step\n` ×4 then close, the session advanced 1 step on both lib-next and minors-d (scratch drain.py).
  - The comment says "a closed client's lines not run yet still run". The fix is right for the single-line case it targets.
  - There is no double delivery or reordering.
- m5 (`end stop`): it is written only when `!session_on()`, so session saves are unaffected. Fine. A test that records a replayed window script with an early stop would pin it.

## Constraints
- C1: the new check does nothing with -m: it answers true. A window opened under `-m` is still not protected against gate 16 m1 prefixes.
- C2: paths (6a70861): relative --record, --replay and spill paths now resolve against the process's start directory, recorded at re-exec. The session `.scr` paths (loadSoft, absolute session dirs) and python storage (absolute paths) are unaffected. window-scripts.sh and store-verdicts pass.
