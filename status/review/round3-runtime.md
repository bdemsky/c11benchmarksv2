# Review round 3, C11Tester runtime (wt-review3 @ 21f8ee0), 2026-12-09 ~21:10 UTC
R = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/runtime
Build+run: $R/b.sh file "<opts>" (EXTRA=-D... for variants). Sub-reviewer repros in $R/randrt, $R/fdrt.
SAFETY: run fd reproducers (esp. fdrt/d1.c) only under `ulimit -v` and a short timeout: one grew to 158 GB.
Note: reviewed before 69df182 (T12 fork/spawn pipes, exec stdout fix e4ffd63) and 0adcea7 (getattr):
recheck 10, 11, 14 first.
Owners: P = primitives/fd agent, T = timed agent, F = randomized execution agent.

## Major
1 [P] -g: condvar init twice at one address loses every execution silently (pthread_cond_init /
  set_word_location plain store + resetShadow). t/re4.cc -DROUNDS=2, t/re3.c -DMI=0 -DCI=1.
2 [P] -g: futex with >=2 wakers false deadlock: trust_wake plain release store; two wakes mo-unordered
  (mo_maximal relaxed). Make wake an acq_rel RMW. t/fx4.c, t/fx1.c -DNT=3.
3 [T] -g: polling loops unbounded when an iteration has two timed sites or a lock/unlock
  (timeoutCheck needs same site + no effective write). t/to1.c to2.c to6.c to7.cc, fdrt/n2.c.
4 [P] both: trywrlock/timedwrlock block instead of EBUSY when first lock word's owner holds a read lock
  (rwlock_first_busy). t/rw1.c rw2.c, ref/wm.out r22_032/068/104.
5 [P] randomized execution: pthread_rwlock_init on a used rwlock at same address breaks it. t/re5.c -x 2000.
6 [F] randomized execution: sched_yield lone-spin check false livelock (yield_writes reset before compare).
  randrt/y3.c y1.c y2.c y6.c.
7 [F] randomized execution: mixed-width atomics stale values; T10 fix incomplete (needsConversion; wide stores
  recorded only at base). randrt/w5.c w4.c w1.c.
8 [P] -g: two readers of one pipe/eventfd hang the process in the kernel (real read between RMW
  parts). fdrt/c5.c c6.c b4c.c.
9 [P] randomized execution: thread blocked forever in read()/poll(-1) on modelled fd never reported, memory grows
  unboundedly. fdrt/d1.c d2.c b3.c f4.c.  (ULIMIT!)
10 [P] both: pipes written by an unseen writer broken (fork child writes). fdrt/a1.c a1b.c a2.c a4.c.
   (maybe fixed by 5272815; recheck)
11 [P] stale channel mapping after fclose of fdopen'ed pipe end. fdrt/a3.c.
12 [T] -g: lost wakeups via std::atomic::wait missed at default -T 2 (libstdc++ yields 4x first).
   fdrt/k19.cc.
13 [T] randomized execution: timed locks/joins sleep a quarter of remaining timeout even when available
   (model_retry_pause). randrt/c6_0.exe c6_2.exe.
14 [F] exec* wrappers overwrite forked child's stdout redirection. randrt/e1.c (probably fixed by e4ffd63; recheck).
15 [T] pthread_cond_timedwait ignores condattr_setclock(CLOCK_MONOTONIC). randrt/c8.c.
16 [T] randomized execution: timed cond wait with passed deadline never releases the mutex. randrt/c7.cc -DZERO=0.
17 [P] pthread_cond_init/signal/destroy as the program's first pthread call segfault (no createModelIfNotExist). randrt/c9_0.exe.
18 [P] -g: poll mixing modelled and unmodelled fds explodes / can crash. fdrt/f1.c m1_4.c.
19 [P] -g: rwlock users with canonical tid >= 12 (shared word) blow up exploration. ref/ws/r61_065.c, t/rw3.c.
20 [T] -g: virtual clock goes backwards across threads after a sleep (per-thread floor). t/ck1.c.

## Minor
21 [T] -g short cv.wait_for never no_timeout (1 ms per event). t/cvs.cc -DMS=5.
22 [T] -g bounded retry loops with an atomic read: hedged "raise -T" deadlock; timed polls on pipes.
   t/to4.c, fdrt/r2/t6.c t5.c; doc 4.5 out of date.
23 [T] trust_site is one global; stale sites (sysfutex.cc:379, :505; cmodelint.cc:473).
24 [T] -g timed FUTEX_WAIT with matching word always times out, never returns 0.
25 [-] design note: trylock fails on stale word after observing later acquisition (RC11-allowed).
26 [T] timespec_get not virtualised (randrt/c4.c); tv_sec near INT64_MAX overflows (randrt/c2.c).
27 [P] randomized execution: while(atomic_exchange(&lk,1)); on unreleased lock never reported (randrt/l2.c).
28 [T] sleeps before the model exists take no time (randrt/c5.c).
29 [F] perf: -m without -r rescans trace while blocked (m1.c quadratic); first atomic store to N
   locations quadratic (q1.c); free() up to 64 KB O(size); blocked reader one sleep+load per virtual ms.
30 [P] epoll on nonblocking modelled eventfd: replay mismatch in -g (fdrt/f3.c).
31 [P] eventfd read count<8 EAGAIN not EINVAL; dup to fd>=1024 / F_DUPFD not counted as writer.
32 [F] -G stops an execution at an assertion; complete executions reachable only through a later revisit not counted (fdrt/f3p.c).
Not bugs: z1.c (RC11 vs GenMC v0.20 difference); compare.py counts "Unordered writes" graph as extra class (harness bug: fix compare.py) [me].
