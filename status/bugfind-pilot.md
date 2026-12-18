# Bug-finding pilot (2026-12-18): results

**Setup**
- Tool: codexfix 3af234d, staged at ~/mc/bugfind-lib.
- Subjects: Opus 5.5, one fresh agent per subject. Corpus and key are in key.md; the protocol is in protocol.md.

**Score: 12 of 12 correct.**
- 9 of 9 buggy subjects detected, and every one localised to the seeded line(s) with the right mechanism and a correct fix (S08's fix is a valid alternative: a fence rather than the original seq_cst RMW).
- 3 of 3 clean subjects called clean, so 0 false positives.
- Cost: about 37–47k tokens and 6–11 tool calls per subject, 30–95 s wall time after the last tool call. Raw numbers are in usage.txt.

**How the bugs were found**
- Every buggy subject was found by one-shot randomized execution within at most 20k runs, plus reading the code.
- Model checking:
  - -g/-G was used on the clean subjects, for evidence of exhaustiveness (S02, S03, S04), and once on a bug (S12, at execution 15).
  - No subject used windows or the session explore features.
  - **Ceiling effect:** these programs are too easy to tell randomized execution apart from agent-guided exploration or model checking.
- The two race-only bugs (S06, S10; 0 assertion failures) were found because the subjects checked race_executions.

**Interface friction (fix before the main experiment)**
1. The RandomResult repr omits race counts, so buggy=0 looks clean. It isn't subscriptable, though the guide names its fields.
2. Randomized execution results give no failing execution number or replay script for a bug (S01, S06, S11 had to rerun the binary).
3. Race reports give raw PIE offsets; agents have to run addr2line themselves.
4. `--session-file` given a replay script prints "unknown command" per line and does not fail. `--replay` is only in scripts.md.
5. Session scripts go to /tmp/c11tester-session-* and ignore TMPDIR.
6. Spin-lock deadlocks are reported as Livelock. Spin-wait starvation livelocks are not told apart from real hangs.
7. Whole-program -g/-G is buried in the agent guide. "blocked" is explained only in genmc-mode.md. The -G summary has no explicit exhaustive line. The randomized execution summary prints "Model-checking complete".
8. `-h` runs the -M and -w text together. It is unclear whether -g explores spurious weak-CAS failures.

The corpus builder also found:
- -g misses the spin-lock lock-order deadlock (S05: incomplete with event_bound, no bug); randomized execution finds it.
- Randomized mode counts races outside `buggy`.
- The exit status is 0 even when bugs are found.
- -g's first_execution counts pruned executions.

Raw results, key and protocol: experiments/bugfind/ (gitignored, local only).
