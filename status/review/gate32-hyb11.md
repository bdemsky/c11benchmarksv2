# Gate 32: hybrid step 11 — futexes and semaphores on wait queues under `--prim=event`

Branch hyb11-futex in wt-hyb11, `git diff 4585d56..hyb11-futex` (447f6cb, e6a8236, 2b61ea1, 0d9ed16 merge, 2001ae5, 4ec305b). This is the only review this diff gets.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate32/` (below: `$G`).
- Probe programs and the build script are in `$G/p/`. `./build.sh [-nog] f.c` links against wt-hyb11, with the lib-next plugin.
- The session files are in `$G/sess/`.
- The diverging scripts are in `$G/bad/`.
- The outcome-set table is `$G/outcomes-q.txt`.

## Verdict

**The step 11 machinery works.**
- Wait queues on model mutexes and condvars, the TW_PICK on a wake, timed waits through TimedWait, and static queue storage all behave as claimed.
- Regress, fork-replay, window-scripts and trace-hash stability are all clean.
- The FUTEX_WAKE(1) bug that word misses is real.
- **m7 is a real libstdc++ 15 bug.** It is not a tool artifact.
- **The m8 analysis is right for release-or-stronger RMWs.** The patch is broader than the analysis, though (M1).

There are **three majors**, each with a small fix:
- **M1:** the m8 fence also fires after relaxed or acquire RMWs, which hides a real ARMv8 lost wakeup.
- **M2:** FUTEX_WAKE_BITSET ignores bitsets. `-g --prim=event` then reports a false deadlock deterministically.
- **M3:** `sem_getvalue` is not an event under `--prim=event`, so `-g` misses outcomes.

Two pre-existing problems should become TI entries. Neither is caused by this diff (P1, P2).

## Runs

| check | result |
|---|---|
| `test/regress/run.sh`, all 361 files, CDSPASS=lib-next, 3 shards | **1154 passed, 0 failed** (412+379+363) |
| Same, with `REGRESS_EXTRA=--prim=event` | 1139 passed, **15 failed**. All 15 are expected: lines pinned to `--prim=word` counts or refusals (sem-reinit, nodl-sem-mutex, timedjoin, trust-site-per-call, virtual-clock-cxx, prim-event-sem-post2/cv-picks/cv-condsync word lines, window-refuse/abba/prim-event-kinds/session-prim-event refusals, session-window-ht word session). This matches the author's 15. |
| `test/hybrid/fork-replay.sh` | **42 passed, 0 failed** |
| `test/trust/window-scripts.sh` | **1154 passed, 0 failed** |
| Author's stab11.sh, replaying with wt-hyb11 | **561/561** matched (the author's 1122 counts two libraries) |
| `-g`→randomized execution replay (greplay.sh) | l10 **20 ok / 4 diverge**. d5-sc (no futex) **22 / 8**. **d5-sc diverges identically on lib-next** (P1). q10 (70 semaphores, past the 64-queue static pool): 2/2 ok. |

## Major

### M1. The m8 fence fires after any RMW; ARMv8 orders only a release RMW before an `ldar`

`check_current_action` sets `last_write_rmw = curr->is_rmw()` whatever the memory order. The comment and the doc say "a release (or stronger) RMW". On ARMv8:
- A relaxed or acquire RMW (`ldadd`/`ldadda`, or `ldxr`/`stxr`) is not ordered before a later `ldar`.
- Only a store-release, as in `ldaddl`/`stlxr`, is ordered before one.

So `x.fetch_add(1, relaxed); x.notify_one();` against `x.wait(0)` can really lose the wakeup on ARMv8. This is a libstdc++ bug on ARM: the standard forbids a lost wakeup there whatever the order. The patch hides it.

**Reproducer:** `$G/p/m8-relaxed-rmw.cc`.

| `-g -G` | lib-next | hyb11 word | hyb11 event |
|---|---|---|---|
| m8-relaxed-rmw (relaxed RMW + notify) | 1 deadlock | **0** | **0** |
| m8-release-rmw (release RMW + notify) | 1 deadlock | 0 | 0 (correct: hardware forbids it) |
| m8-release-store (release *store* + notify) | 1 deadlock | 1 deadlock | 1 deadlock. Correct: real on x86, where the store sits in the store buffer while the SC `mov` load of `_M_wait` reads 0. |

**Fix (one line):** set the flag only for an RMW whose write is release or stronger (`is_rmw() && is_release()`). See the m8 recommendation below.

### M2. FUTEX_WAKE_BITSET ignores the bitset: a false deadlock

`model_futex` treats `FUTEX_WAKE_BITSET` as `FUTEX_WAKE`, and `FUTEX_WAIT_BITSET`'s mask is dropped. A wake with mask 1 can therefore pick a waiter that waits with mask 2. That waiter returns (harmless), but the mask-1 waiter sleeps forever.

**Reproducer:** `$G/p/q2b-bitset.c`. A (mask 1) and B (mask 2) wait on the same word. Main sets f=1 and does WAKE_BITSET(1, mask 1), joins A, then sets f=2 and does WAKE_BITSET(1, mask 2). The program is correct.

| | `-g -G` word | `-g -G` event | randomized execution `-x 3000` word / event |
|---|---|---|---|
| deadlocks | 0 | **4** | 9 / 12 |

The script `[1.7] notify_one notify=3` shows the mask-1 wake picking thread 3 (mask 2). The randomized execution code is pre-existing, so randomized execution was already wrong in both modes. This diff makes `-g --prim=event` find the false deadlock exhaustively, where word `-g` did not.

**Fix:** keep the waiter's mask per waiter, or give each (word, bit) its own queue. If neither is done before step 12, refuse or warn on a mask other than `FUTEX_BITSET_MATCH_ANY`.
- glibc and libstdc++ use MATCH_ANY, so real exposure is small.
- It is still a false bug report.

### M3. `sem_getvalue` under `--prim=event` reads a plain field: `-g` misses outcomes

In event mode, `sem_getvalue` returns `*sem_count(s)` without an event and without taking `q->m`. The value it returns is not part of the graph, so graphs that differ only in it collapse into one.

**Reproducer:** `$G/p/q4-getvalue.c` (a post races a getvalue).
- word `-g`: `v=0` and `v=1` (2 complete).
- event `-g`: **only `v=0`** (1 complete).

**Fix:** lock and unlock `q->m` around the read. That makes it a mutex chain event.

## m8: recommendation

**Is the analysis right? Yes, for release-or-stronger RMWs.** In libstdc++ 15 `bits/atomic_wait.h`:
- The notifier does the user's RMW, then `_M_notify`. That performs `_M_waiting()`, a seq_cst load of `_M_wait`, and skips `__platform_notify` if the load reads 0.
- The waiter does `_M_enter_wait` (a seq_cst `fetch_add` on `_M_wait`), spins, then `futex(WAIT, val)`. The kernel does `smp_mb` (futex_q_lock / `futex_hb_waiters_inc`) before it reads the word.

That is store buffering with a non-SC first write on the notifier's side, which RC11 allows: there is no psc edge from the waiter's fence to the notifier's load through a non-SC write. Hardware forbids it:
- **x86:** the `lock`-prefixed RMW is a full barrier.
- **ARMv8:** the `stlxr`/`ldaddl` release write is ordered before the `ldar` (RCsc).
- **POWER:** GCC and clang emit a leading `sync` before a seq_cst load.

On the waiter's side, the `ldaddal` (or `lock xadd`) plus the kernel's `smp_mb` order the RMW before the word read. The author's exclusion of release *stores* is right because of x86, and the tool still reports that case (above).

**Is it narrow? Mostly.**
- **Which loads match.** Only seq_cst loads whose innermost position is `bits/atomic_wait.h` match. On Linux that is `_M_waiting()` only: the non-platform `_M_do_wait` path is not compiled, `_S_do_spin` loads are acquire, and `atomic_timed_wait.h` is not matched.
- **Semaphores are not touched.** `counting_semaphore` notifies through `__atomic_notify_address_bare`, which has no `_M_waiting`.
- **Hidden bugs: (a) ARMv8 relaxed and acquire RMWs** (M1), until the order check is added.
- **Hidden bugs: (b) user code around `count_down` and `notify` gets a full SC fence.** That is stronger than C++ gives. `$G/p/m8-sb-latch.cc` (SB with `y=1; latch.count_down(); r1=z` against `z=1; fence_sc; r2=y`): lib-next gives 4 outcomes including `r1=r2=0`; hyb11 gives **3**. That outcome cannot happen on x86, ARMv8 or POWER either, so this hides a portability bug only, not a hardware bug.
- **Programs that do not use libstdc++ atomic waiting** (atomic::wait/notify, latch, barrier, atomic_flag::wait) see no change. The control `$G/p/m8-sb-rmw.cc` keeps all 4 outcomes.
- **Without `-g` in the build there are no positions, and the false deadlock returns silently.** `$G/p/m8-latch-nog.exe`: 6 deadlocks in both modes, the same as lib-next. Nothing tells the user why.
- **Other libstdc++ versions.** The rule is tied to libstdc++ 15's header layout. GCC 16 moves the waiter pool into `libstdc++.so`, which is not instrumented, so the rule neither fires nor is needed there in this form. libc++ is not covered.

**Recommendation: keep it on by default, but:**
1. Require a release-or-stronger RMW (M1). This is the only must-fix.
2. Add an opt-out such as `--strict-rc11` (or `--no-libstdcxx-hw-order`) for users who want pure C++ semantics. Name it in the doc next to the SB-latch strengthening.
3. Print a one-time note the first time the fence fires ("libstdc++ atomic wait: assuming hardware order of RMW then seq_cst load"). The added order is then visible in the output and in scripts. The fence event already carries a label.
4. Make it robust when there is no debug info. Recognize `_M_wait` by address: the static `__waiter_pool_base::_S_for(const void*)::__w` array is in `.symtab` even without `-g`, and symbols.cc can resolve it. That replaces or backs up the position test. At least, document that `-g` is required, and add a hint to a deadlock report whose blocked thread is in a futex wait on a libstdc++ pool word.

Do not merely document it as a known false positive. `std::latch` and `std::barrier` would then report false deadlocks in ordinary correct programs. That is worse for the user than a hardware-justified strengthening that is visible and can be switched off.

## m7: confirmed real (libstdc++ 15 `counting_semaphore` ABA)

- `semaphore_base.h:197` `_M_acquire` calls `__atomic_wait_address_bare(&_M_counter, pred)`.
- `atomic_wait.h:443-452`: `_S_do_spin` loads `__val` (acquire) once, then spins `pred()` up to 16 times, then calls `__platform_wait(addr, __val)`, a FUTEX_WAIT with that **old** value.
- `_M_release` (`semaphore_base.h:236`) notifies only when `fetch_add` returns 0.

So a waiter that reads `val=2` spins while the others hold both permits (count 0). The others then release, 0→1 (a wake with nobody asleep) and 1→2 (no wake), and the waiter's FUTEX_WAIT(2) sleeps with nobody left to wake it.

gate18's randomized execution script `sem.scr` is exactly this:
- [4.2] reads 2 at atomic_wait.h:358.
- T4's spins read 0.
- [3.17] releases 0→1 and wakes.
- [2.15] releases 1→2 without a wake.
- [4.27/4.28] T4 locks and waits, with the count at 2.

`test/regress/sem-aba-libstdcxx.c` is a faithful transcription of the algorithm, with the spin shortened to 1. On hardware the bug needs all 16 spins inside the window: rare, but legal under SC. The tool does not wrongly blame libstdc++. I could not reach GCC bugzilla (bot-blocked) to cite the upstream PR. I believe this is the issue GCC 16's atomic-wait rewrite addressed, but that is unverified.

## Missed behaviours: event vs word outcome sets (`$G/outcomes-q.txt`)

| probe | result |
|---|---|
| q1 FUTEX_WAIT without a loop (spurious wakeup) | SAME. **Neither mode gives a spurious wake** (`r=0 f=0`). Randomized execution does produce them through condvar `spurious=`. See constraint C1. |
| q2b WAIT/WAKE_BITSET | **event: false deadlock** (M2) |
| q3 CMP_REQUEUE(nr_wake=0, nr_requeue=1) to a never-woken word2 | Both modes **miss** the real lost wakeup: requeue is modelled as wake-all. Event also returns r=1 (word: 0). See C2. |
| q4 sem_getvalue racing sem_post | **event misses v=1** (M3) |
| q5 sem_timedwait racing a post | SAME (got it; or timed out with the count left at 1) |
| q6 FUTEX_WAKE(2), 3 waiters | event finds the real lost wakeup (180 buggy, 3 groups); word misses it. Real. |
| q7/q8 Drepper mutex, 3 threads (correct / lock re-sets state 1 → lost wake) | `-g` does not finish in 200 s in **either** mode. Randomized execution `-x3000` finds q8's deadlock in both (9 and 10). |
| q9 futex sequence-condvar | SAME |
| prim-event-futex-wake1 (FUTEX_WAKE(1), 2 waiters) | Real, enumerated by hand: both waits must take `q->m` before the wake's lock (otherwise hb forces the read of 1), and the wake picks either waiter. 2 orders × 2 picks = **4**, which matches. |

**SC fences around FUTEX_WAIT/WAKE match Linux.** `futex_wait` runs `smp_mb()` (A, in `futex_q_lock`) before it reads the word. `futex_wake` always runs `smp_mb()` (B, in `futex_hb_waiters_pending`). User code relying on a futex call being a full barrier is relying on de-facto kernel behaviour, which is acceptable. The fences do not hide hardware-real bugs.

## Duplicates, blocked and pruned

- **No duplicates** on prim-event-futex-wake1, sem-post2, q6, l11 or latch at `-v1`.
- The duplicate check is now applied to BUGGY graphs. A bug ends the execution, so a buggy graph is final and is reached once under optimality. The extension is sound and changes only counting and printing.
- **The blocked and pruned counts are TruSt probes** of the queue mutex chain (`blocked@mutex` groups: a lock waiting for a revisit). They are not lost behaviours: outcome sets equal word, or are larger where word is wrong. They are costly, though (Performance).

## Replay (-g → randomized execution)

- l10 4/24 and d5-sc 8/30 diverge.
- **d5-sc diverges identically on lib-next 4585d56**, so this is not caused by this diff.
- **It is not TI-24/25/26.** The failure is "the write it names cannot be read here" on a seq_cst RMW or load (P1).

## Windows and sessions (`$G/sess/`)

Session `s1.txt` on prim-event-futex-wake1, with both waiters parked by `hold 1` + `step`:
- The window opens. The stall reason names the queue condvar.
- `explore` is exhaustive: **0 complete, 2 buggy** (correct: one waiter is always left asleep).
- A second window from an earlier state works (19 complete, 4 buggy).
- The claims are honest.

However, `continue 1` and `restore 3`/`restore 4` **diverge**: "thread 2 is not runnable", and `continue` then reports `outcome: complete` for a buggy window execution, with `"diverged":true`. The same happens with plain condvars (`$G/sess/cv1.c`), so it is pre-existing (P2). The regress session test passes because it reaches the parked state with `pick`, not through a hold-stall.

## Pre-existing (not from this diff); file as TI

- **P1. `-g` scripts whose mo disagrees with step order do not replay in randomized execution.**
  - `$G/bad/d5-sc.exe-e14.scr`: the RMW [3.6] reads 2.3, so 2.4 is mo-after [3.6], but the script runs 2.4 first. Randomized execution places writes in mo by execution order, so [3.7] cannot read 2.4.
  - The script emitter should linearize the graph so that RMWs read the mo-latest write: `porf ∪ mo` order.
  - Reproduced on lib-next. It affects l10 (futex mutex) and every seq_cst RMW program.
- **P2. Session `restore`/`continue` via replay of a state reached through a hold-stall diverges.**
  - The state's script contains randomized execution's `spurious=N` condvar wake-ups, which do not replay ("thread 2 is not runnable").
  - Randomized execution's own end-of-execution scripts with `spurious=` replay fine (40/40), so the problem is specific to the stall.
  - It affects condvars (step 10), and now futexes and semaphores. Divergence is reported, not silent.

## Minor

- m1. The comments in cmodelint.cc and in genmc-mode.md say "release (or stronger) RMW", but the code checks any RMW (M1).
- m2. The CMP_REQUEUE word read is outside `q->m` and has no fence. The kernel compares under the bucket locks. The only effect is EAGAIN vs a wake-all.
- m3. `explore` replies `"bugs":[]` with `"buggy":2` for deadlocks. Pre-existing (the cv1 window does the same), and it contradicts doc/session.md:128.
- m4. A futex EAGAIN retry loop (waiting with a stale expected value while spinning on another flag) never ends under `-g`, in both modes. Pre-existing, in the TI-23 family.

## Constraints

- C1. `-g` (both encodings) never gives a spurious futex or semaphore wake-up. Code that assumes there is none is not checked. Randomized execution does produce them.
- C2. REQUEUE and CMP_REQUEUE are modelled as wake-all. Lost wakeups of requeued waiters (on uaddr2) are missed in every mode.
- C3. The m8 rule needs debug positions and libstdc++ 15's header layout (see above).
- C4. The 64-entry static queue pool overflows into the snapshot heap. That was tested with 70 semaphores, and replay still matches.

## Performance (only the >10x cases)

`-g -G`, event vs word:

| program | executions | time |
|---|---|---|
| l11-sem-two-post | 864 vs 64 | 2.19 s vs 0.17 s (**12.7x**) |
| q6-wake2 | 5492 vs 125 | 7.7 s vs 0.18 s (**42x**) |

The cost is the queue mutex chain: blocked + pruned make up 90 % of the executions. Part of q6's cost is real (event finds 180 buggy graphs that word misses). This is not quadratic; performance is deferred by the user.
