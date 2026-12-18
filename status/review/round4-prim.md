# Review round 4, primitives and fds (wt-review4 @ 62dd0cf, diff from 21f8ee0), 2026-12-10
R = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review4/prim
Build+run: `$R/b.sh file "<opts>"...` (EXTRA=-D... for variants, TAG=x names the exe, TMO seconds,
RAW=1 unfiltered). It builds as test/regress/run.sh does (clang-21 -O1 -g, plugin
wt-review4-llvm/build/libCDSPass.so, -lmodel of wt-review4) and runs under `ulimit -v 8000000` and
`timeout -s KILL`.
SAFETY: 2, 3 grow memory at ~650 MB/s: run only under the ulimit (b.sh sets it).
Scope: pipe.cc, epoll.cc, sysfutex.cc, pthread.cc, mutex.cc, conditionvariable.cc, threads.cc
(rwlock slots), lone-spin no-op RMW rule, prctl.

## Major
1 -g: an eventfd written with writev is never counted: false deadlock.
  pipe.cc:472-490 (chan_write). writev calls chan_write(c, fd, NULL, 0, iov, iovcnt); the eventfd
  branch computes `add = n >= 8 ? *(uint64_t *)buf : 0` with n == 0, so add is 0 although buf was
  pointed at iov[0]: the kernel's counter is 1, the model's word stays 0. A -g reader loads 0 and
  blocks (assume) on the latest write. Randomized execution is saved by the kernel check (the channel escapes).
  Repro: $R/f1.c (thread writev()s 1 to an eventfd, main read()s it).
  `$R/b.sh f1.c "-g"`: observed `[BUG] Deadlock detected (every thread is blocked ...)`, complete
  executions 0, buggy 1. Expected: 1 complete (+ blocked), no bug. `-x 50`: 50 bug-free.
  Fix: n = iov[0].iov_len when the value is taken from the iovec (pipes are fine: fd-writev.c).

2 randomized execution: poll/select/epoll with no timeout on a channel that left the model, which nothing will
  ever write, is not reported and allocates until memory runs out (round-3 #9 again, on the
  escaped path). epoll.cc:226-231 / :252-257 / :362-368 / :395-399: random_fd_wait is used only
  while `only` (every fd modelled); an escaped channel goes to wait_ready(probe, -1) (epoll.cc:97
  loop), whose model_nanosleep slices take no time when no other thread can run.
  Repro: $R/f4.c (pipe; dprintf to it [escape]; read the byte; poll(&pf,1,-1)).
  `$R/b.sh f4.c "-x 2"`: observed RSS 5.3 GB after 8 s, then `Segmentation fault at 0x8`,
  `execution process ... exited with status 139; run aborted` (the 8 GB ulimit). Expected:
  "Deadlock detected" (or, as read() does in fd_wait_kernel when alone, a wait in the kernel).
  -g: cut at the event bound with the INCOMPLETE warning (acceptable).
  Related, same root, no memory growth: a blocking read() on such a channel waits in the kernel
  forever (fd_wait_kernel, pipe.cc:644-645 `alone ? -1`), silently:
  `EXTRA="-DPRE -DDEAD" $R/b.sh f2.c "-x 50"` runs until the timeout kills it, no report.

3 randomized execution: poll/select take a fully modelled pipe out of the model by a race with a reader, after
  which a real deadlock becomes finding 2 (no report, runaway memory, crash).
  epoll.cc:215 / :140 (poll_adjust), :318 (fdsets::adjust), pipe.cc:848-852 (fdm_readable). The
  probe asks the kernel first (`real(fds, n, 0)`), then fdm_readable does the model RMW (chan_load),
  which can switch threads: another reader takes the data in between, the model word is then 0
  while the stale kernel answer says readable, and fdm_readable concludes "a writer the model does
  not see" and calls chan_escape. No unseen writer exists.
  Repro: $R/f3.c (two threads loop poll(-1) + nonblocking read(1 byte) on one pipe; main writes
  one byte: one consumer must block forever, a deadlock).
  `$R/b.sh f3.c "-x 300"`: observed 6-41 executions report "Deadlock detected", then one execution
  sits in wait_ready (gdb: poll_at -> wait_ready at epoll.cc:231), RSS 3.2 GB at 5 s, 6.3 GB at
  10 s, `Segmentation fault at 0x8`, run aborted with status 139. Expected: every execution
  reports the deadlock. -g reports it (1 buggy). `EXTRA=-DNW=2` (no deadlock) is fine in both.
  Fix idea: ask the kernel again after the load (no switch in between), as chan_read does, before
  deciding the channel has an unseen writer.

4 both modes: epoll interest list drops a pipe whose registered descriptor was closed while a dup
  keeps the open file alive: false deadlock. epoll.cc:481-497 (epm_closed), comment admits "dups
  are not followed". The kernel keeps the registration until the last descriptor of the open file
  description closes; the model drops it on close(fd), then answers epoll_wait from the remaining
  (modelled) entries only.
  Repro: $R/e1.c (epoll: pipe read end + an eventfd never written; dup the read end, close the
  original; a thread writes the pipe; epoll_wait(-1)). Native (`$R/e1.native`): "OUT ok".
  `$R/b.sh e1.c "-g" "-x 20"`: observed `[BUG] Deadlock detected` in both (-g: complete 0, buggy 1).
  Expected: no bug. Fix: when the closed fd's channel has other descriptors (c->fds > 1) give the
  list up (n = -1: the kernel answers) instead of removing the entry.

5 -g: pthread_rwlock_init is 12 modelled stores per lock, with the cost 43ba873 removed for
  mutexes (mutex-init-many): a program that initializes many rwlocks becomes unusably slow.
  pthread.cc:556-567 (commit 7371e2c). Time is quadratic in the number of inits.
  Repro: $R/rwp.c (NL rwlocks, 3 threads wrlock/unlock lock 0; 6 executions).
  `EXTRA="-DINIT -DNL=32" $R/b.sh rwp.c "-g"`: 12 s; NL=64: 51 s; NL=128 and 256: killed at 100 s.
  Without -DINIT (static initializers), or with mutexes: well under a second.
  Expected: as mutex/cond init now do, stores only for words whose address was used before
  (trust->hasLocation), resetShadow otherwise. (A performance finding, listed here because the
  run does not finish; no wrong verdict.)

## Minor
6 pthread_cond_timedwait on a condition variable not yet in the map calls
  pthread_cond_init(p_cond, NULL) (pthread.cc:721-722), i.e. init == true, where every other
  first use calls cond_init(p_cond, NULL, false): in -g it zeroes the word, resets the shadow and,
  if the address was used before, adds a "cond init" store by the first waiter, exactly what the
  comment at conditionvariable.cc:158-166 says must not happen (not ordered before the other
  threads' first accesses). No wrong verdict found ($R/c1.c -DLIFE1: same counts as without);
  one-word fix (cond_init(p_cond, NULL, false)).
7 A thread that exits holding a read lock and is joined hands its word, with the count, to the
  next thread given that slot (threads.cc:657-666, documented at pthread.cc:343): that thread's
  rdlock nests on the dead thread's count and its extra pthread_rwlock_unlock releases the dead
  thread's lock with no "does not hold" report. $R/rw1.c -DV=0 runs clean in both modes (before
  the hand-down, by thread id, the second unlock was reported). Only for programs that are
  already wrong.
8 close_range() and closefrom() detach channels but do not call epm_closed (pipe.cc:757-778):
  a closed epoll descriptor stays `known` and closed fds stay in the kept lists. Not reproduced.

## Checked, no finding
- Futex wake as acq_rel exchange, timed FUTEX_WAIT: $R/x1.c (1-2 waiters, 2-3 wakers, timed and
  untimed, and a seeded lost wakeup): no false deadlock, the real one is found.
- rwlock try-locks and slot hand-down: $R/rw1.c V=1..4 (generations of joined threads, join by a
  sibling, readers of the first word, two try-writers + try-reader): clean in -g and -x 200.
- Mutex/cond init stores only with hasLocation: $R/mi1.c (re-init under a lock), mi2.c (heap),
  mi3.c (stack) explore the expected executions; no replay mismatch.
- First-call model creation: $R/fc.c V=0..8 (destroy, broadcast, timedwait, timedlock, rwlock
  unlock, recursive init, unlock, prctl names): no crash; prctl truncates to 15 bytes.
- Lone-spin no-op RMW rule: $R/l1.c W=0..5 (holder in usleep, sem_timedwait, cond_timedwait,
  poll, timedlock before releasing): no false livelock.
- Two readers of one pipe in -g: $R/g1.c finds the order-dependent assertion for either reader
  (-G and randomized execution); slow forked writer ($R/f5.c): no memory growth, correct data.
- test/regress fd-*, rwlock-*, cond-*, futex-*, mutex-*, lone-*, prctl-*: 117 passed, 0 failed.

## Unconfirmed suspicions
- hasLocation makes the presence of the init store depend on what ran earlier in the physical
  schedule. If an address is reused with no model-visible ordering between its two lives (an
  unmodelled hand-off), a revisit could keep the store while deleting the events that caused it:
  replay mismatch. Not reachable in my attempts (glibc arenas and thread stacks do not reuse
  across threads here).
- -g, a set that mixes modelled and other descriptors in poll/select now takes the kernel's
  answer with no channel load (epoll.cc:133-134): replays may diverge on it (documented as not
  covered); not tested.
- Finding 3's stale-kernel-answer pattern is also in fdsets::adjust (select/pselect); only poll
  was reproduced.
