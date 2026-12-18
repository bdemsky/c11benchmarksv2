# Gate 38: scale-ti14 (TI-14 coherence floor, TI-29 SCFast), `git diff f068301..scale-ti14`

Verdict: **no majors. Mergeable.** I found no soundness problem in either commit, by reading the code or by testing.

Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate38/
(gen.py is a random litmus generator; one.sh / corp1.sh compare lib-next with the check build; rand-*.txt and corp.txt hold the results.)

## What was run

All runs used builds from `git archive scale-ti14`: a normal build, and a check build with `-DTI14_CHECK -DTI29_CHECK` plus counters I added to report how often the certificate and the floor fire.

- **Suites:**
  - run.sh, full, with CDSPASS=lib-next: 1385 passed, 0 failed.
  - fork-replay.sh: 43/0.
  - window-scripts.sh: 9/0.
- **TI-29, random -g litmus (check build against lib-next):**
  - Programs: 2–4 threads, mixed sc/rlx/acq/rel, RMWs, CAS, SC and acq/rel fences, plain stores to atomic locations (NA materialisation).
  - Plain -g: 400 programs. SC-heavy -g: 600 programs. Window mode (`--window=4..12`, adopted prefix, S-cut): 300 programs.
  - Counts were identical in every case, with no TI29_CHECK exit.
  - The certificate answered yes for about 322k SC reads that read an *older* write (the psc path, not just the latest write). So the risky branch was exercised heavily.
  - One program, s2055, timed out on lib-next at 60 s. Given 1500 s, lib-next gave the same counts as the new build (31261 complete, 10718 pruned).
- **GenMC corpus sample:** 120 random variants with -g, check build against lib-next.
  - 105 identical, about 46k older-rf SC certifications, 0 check exits.
  - The other 15 did not compile with my include flags, so they did not run.
- **TI-14, random randomized execution with long write loops (66–140 stores, RMWs or loads per loop):**

  | Run | Programs | Floor drops checked | TI14_CHECK exits |
  |---|---|---|---|
  | Plain | 400 | 13.5k | 0 |
  | Mixed-size loads plus plain stores to atomics | 250 | 6.6k | 0 |
  | `-m 300 -f 20` | 130 | 5.0k | 0 |
  | `-m 30 -f 2 -r` | 200 | none (collection keeps the lists short) | 0 |

  Every floor drop was checked against r_modification_order.

## Soundness review

**TI-29: no major.**
- The SC-forward argument holds against SCCheck's definition:
  - scb is po, po;hb;po, hb|loc, co and fr, with no rf.
  - A pending read has no outgoing edges apart from fr into X, and its only incoming edges are hb.
  - So every possible cycle is e -fr-> x(SC, in X) -(hb∪co∪fr)+-> some hb-predecessor of e. That is exactly the reach-vector test.
- The coherence test covers CoWR and CoRR. Reads whose rf is unknown count as constrained, which is conservative.
- With SC fences the certificate only answers yes when the read reads the latest write. The S-cut is handled by maxPreSC < minNonPreSC and by `2*maxPreSC+2 < x1`.
- Each source of extra hb (NA writes at 2c+2, acqcv) only adds predecessors, so it can only turn yes into "don't know".
- Revisits and new executions go through beginExecution, which sets dirty and rebuilds from execAct. Adopt and image restore also set dirty.
- Prim events are left out of both SCFast and SCCheck.
- In a window SCCheck sees a subset of the events; restricting the graph keeps it consistent.

**TI-14: no major.**
- `lastAtMost` gives the same start point as the old backward walk:
  - happens_before is `seq <= cv[tid]`, and equal sequence numbers resolve to the last one inserted, as the walk would meet them.
  - The fence branches cannot fire when the jump is taken. In -g, get_last_seq_cst_fence returns NULL.
- The floor's claim, that w is refused if seq(w) ≤ min(seq(q)−1, tail(q).cv[tid]), matches wouldCycle:
  - An RMW chain runs forward in sequence numbers.
  - checkReachable's special case for an NA store with the same sequence number cannot apply below seq(q)−1.
  - A conversion after build_may_read_from (convertForAccess) only adds edges, through q's chain tail, so a dropped write stays refused.
- Writes with no mo node below floorAt: every older write of a thread that has a later write at the same location gets a node from w_modification_order. -m removes freed writes from the lists and the graph together. The check builds confirmed this empirically.

## Minors

1. **Fixed-seed randomized execution changes once a run of more than 64 drops.** This is deterministic, not noise. With /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate38/f3023.c and `-x 100 --seed 3023`:
   - lib-next reports 81 buggy executions every time, and the new build 80 every time.
   - Execution 1's hash differs: d3634deb… on lib-next, 1e3b1fd0… on the new build.

   So `--seed`/`-e N` reproductions of lib-next runs do not carry over. Scripts that name every rf do: all 6 lib-next scripts replayed with identical trace hashes. The code comment ("draws are what they were") and the author's "8 diffs, all nondeterministic on base" overstate this. Document it as a constraint.
2. **Step 13 interaction (only after merging a35c72e).** Later reads in a glued futex step choose as randomized execution does: namesRF is false, so the floor is on. A glued script recorded on next before the merge can therefore pick a different write after it, when such a read has a run of more than 64 below the floor. The same applies to scripts that end with `end random`, or that have steps without rf=.
3. **TI-29 at the default `-S 1000000` is enabled.**
   - Where SCCheck would give up on a huge graph, the certificate now answers yes. That is sound, but give-ups and counts then differ from lib-next.
   - The check build's TI29_CHECK `_Exit(98)` also fires when SCCheck merely gave up, a false alarm. That branch should exclude `sc->gaveUp()`.
4. **The floor is off in randomized execution whenever FENCE_LOCATION holds any fence**, including acquire or release fences, not only SC ones. This is conservative and costs only performance.
5. **Performance: no regression found.**
   - 200 threads × 20 and 500 threads × 10 store+load: lib-next 0.68 s and 1.96 s, new build 0.44 s and 1.36 s.
   - 20 threads × 2000: 138.5 s down to 1.0 s.
   - Small -g SC programs: the same or slightly faster.
   - Reach-vector memory is nodes × threads × 8 bytes in the model heap, reused across executions. That is negligible next to SCCheck's n² matrices.

## Constraints

- Cross-build reproduction by seed (`--seed`, `-e`) does not survive TI-14 when floor drops happen. Reproduction by script (rf named) does.
- TI-29 changes behaviour only where SCCheck would have given up, at `-S` 0 or ≥ 1e6.
