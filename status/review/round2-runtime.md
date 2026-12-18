# Review round 2, C11Tester runtime (wt-review2 @ 0617f6d), 2026-12-09
Reproducers: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review2/runtime/
(b.sh file.c "<opts>" builds+runs; gm.sh runs GenMC). Paths below are relative to it.

Assignment: T = fix2-timed, P = fix2-prim, F = fix2-random.

## Major
1 [T] -g false deadlock on polling loop around a timed wait: repeated-timeout block
  checks only reads since the last timed call; the loop's stop flag / relock are not
  checked. cmodelint.cc trust_timeout_mark/trust_timeout, conditionvariable.cc:162-198,
  pthread.cc:193-219, sysfutex.cc:222-228,348-363,555-559, execution.cc blocked_is_deadlock.
  t/tw1.c tw2.c tw3.c tw4.c, futex/t1.c t2.c t3.c.
2 [T] -g never terminates on sleep/yield polling loops (while(!load) usleep/sched_yield):
  no blocking rule for loops containing a call. t/poll1.c, t/poll2.c.
3 [T] pthread_timedjoin_np/clockjoin_np never time out (both modes) sysfutex.cc:519-528. futex/t8.c.
4 [T] repeated-timeout rule ignores local state: bounded retries ("give up after N
  timeouts") unreachable; select/pselect location is a stack local. trust.cc timeoutRepeats,
  epoll.cc:86-90. futex/t4.c t5.c t6.c t17.c.
5 [P] pthread_setname_np/getname_np crash: Thread::thread uninitialised until first run
  (sysfutex.cc:473-487, threads.cc:334). futex/t24.c.
6 [P] second sem_init on a used semaphore silently loses executions in -g (plain store +
  resetShadow, sysfutex.cc:328-338). futex/t7b.c t7c.c.
7 [P] pipe/poll state diverges under replay; execution silently dropped (-g). futex/t15.c.
8 [P] std::future/promise false deadlocks both modes; -g hangs with wait_for (futex.cc:32-69). futex/f1.cc (-DTIMED).
9 [T] -g replay nondeterministic for C++ timed waits reading the real clock
  (clock_gettime not virtualised). futex/f2.cc -DSEMT.
10 [F] randomized execution: first atomic access to plain-initialised object walks the action trace
  backwards (quadratic): get_thread_action_at from convertNonAtomicStore. random/p1.c p2.c.
11 [F] randomized execution -m: false assertions after collectActions removes the storing thread's
  action; converted plain store gets a cv without the thread's syncs. random/m3.c (rep.sh).

## Minor
12 [T] missed non-termination when two writes to the spun-on location are mo-unordered
  (mo_maximal on a partial order). t/dl2.c (GenMC --check-liveness reports it).
13 [P] randomized execution never ends on an rwlock deadlock (rwlock_wait yield-retry; barrier, once too). t/p6.c t/fz1.c.
14 [P] rwlock try-locks fail spuriously (rwlock_try_wr, reverse-order release). ref/w3/r12_043.c, ref/w3.out.
15 [-] -g does not forget freed memory (track_frees off under trust): outside GenMC's class; document.
16 [done] nested spin loops region clobber: fixed in next bcbb8c9 + pass 2400558.
17 [T] -g aborts after 62 threads per execution even if joined one at a time (PORF_STRIDE). t/th70.c.
18 [P] sem_trywait retry loops never block (futex/t21.c); futex wakes no-ops hide lost wakeups
  (futex/t11.c); semaphores allow SB in -g not randomized execution (futex/t16.c); getname_np(main) from
  another thread (futex/t28.c).
19 [F] CAS reads carry no access size (cmodelint.cc:31-42). random/t3.c.
20 [F] forget_range keeps mutex/condvar state for ranges over 64 KB (stacks). random/s1.c.
21 [F] collectActions effectively runs only in execution 1 (checkfree never reset; also master). model.cc:398-401.
22 [F] -r with RMWs crashes (execution.cc:2093-2105 / process_rmw). random/m2.c -x 300 -m 5 -f 3 -r.
Not reproduced: sem_wait_until tests trust before model exists (sysfutex.cc:377) [P];
zneMayPass passes in replay when the access that let it pass was deleted [T].

## Found after round 2 (open)
- fork under -g: rare segfault in SCCheck::buildStatic -> ClockVector::synchronized_since
  (scFeasible) after a fork+exec in a model thread (~1/30 before a 1 ms wait change, 0/40 after).
  Suspected: the forked child runs program code before exec and touches model state in shared
  memory. Repro area: scratchpad/prim/t12/ (fd-spawn-child fork_exec part).
- -g replay mismatch (pruned) when poll answers come from the kernel for channels that left the model.
- Not covered by fd model: clone3, raw syscall(SYS_clone), SCM_RIGHTS, fcntl(F_DUPFD).
