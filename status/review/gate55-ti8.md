# Gate 55: TI-8 (signal-handler wrapping), c11tester ti8 813842f (diff 8fd56a5..ti8)

Reruns: regress **1796 passed, 0 failed** (CDSPASS=lib-next/libCDSPass.so, ulimit -v 8000000); fork-replay **56/0**.
The base for every comparison below is lib-next.

## Majors

**M1 (regression): an async signal to a thread blocked in a real syscall is never delivered.**
The trampoline queues the signal, and delivery waits for the next atomic boundary. A thread
blocked in read/accept/waitpid (SA_RESTART restarts it) never reaches that boundary. This breaks
the common watchdog pattern `alarm(N)` + SIGALRM handler that `_exit`s. Base fires the handler at once.
```c
atomic_int y; static void h(int s){ write(2,"WATCHDOG\n",9); _exit(0); }
int main(){ atomic_store(&y,1); signal(SIGALRM,h); alarm(1); char c; read(0,&c,1); return 0; }
```
- `sleep 12 | C11TESTER=-x1 ./wdog`:
  - base prints WATCHDOG after 1 s;
  - ti8 hangs until killed.
- With `select(0,0,0,0,0)` instead of read, ti8 returns EINTR, runs past the call, and fires the handler late.

Suggested fix: when the signal is not in libmodel, run the handler at once (as for sync signals).
That needs a precise "in libmodel" test (see M2). For a wrapper's own blocking syscall, deliver
the handler on EINTR in the wrapper's retry loop.

**M2: a "self" sync signal raised by a syscall inside a libmodel wrapper runs the handler in the
middle of a model RMW.**
- pipe.cc `pipe_write` does `model_rmwr_action_helper` → real write → `model_rmw_action_helper`.
- inside_model is 0 during the real write.
- SIGPIPE (SI_USER, pid = self) counts as `self`, so `call_handler` runs between the RMWR and the RMW.
- Any model operation in the handler corrupts the execution. That includes the standard
  `volatile sig_atomic_t` flag store.

Repro (pipe_sig.c):
```c
static volatile sig_atomic_t got; static void h(int s){ got=1; }
int main(){ atomic_int x; atomic_store(&x,1); signal(SIGPIPE,h);
 int fd[2]; pipe(fd); close(fd[0]); write(fd[1],"a",1); printf("%d\n",(int)got); }
```
`-x2` gives a SEGV inside libmodel (`CycleGraph::addRMWEdge` ← `process_rmw`, or
`r_modification_order`), then "execution process exited with status 139; run aborted".
- An empty handler is fine.
- Base crashes the same way, so this is not a regression, but it is exactly TI-8's claim
  ("handler actions are the interrupted thread's").
- A siglongjmp out of such a handler would also leave the RMWR open.

Fix: queue (do not run) when the current thread is inside a libmodel wrapper, at least while it
has an RMWR outstanding. This is the same "in libmodel" predicate M1 needs.

**M3: the V8 T5 reproducer is not fixed.**
Setup: docker, 16g, lib-next mounted read-only over a staging copy with ti8's libmodel (md5
2c18fc18…), no `--no-wasm-trap-handler`, `--seed 0xb377695cc7e292e4 --epoch
1797071142065198021:3507445612966303`. Result:
- executions 1–16 report F3 (`[BUG] Segmentation fault at 0x7ffea4000030`);
- execution 17 ends with "execution process 83 killed by signal 11; run aborted", rc=139, as before.

gdb (`--exec 17`) shows the sequence:
1. The first fault is the program's: PROBE_W in `cds_atomic_store64` (JSDispatchTable, F3), with inside_model=0.
2. The trampoline correctly runs V8's `HandleSignal`, and its `CoveredMemoryRecordsLock` exchange enters the model.
3. The scheduler then takes *another thread's* pending atomic load at the unmapped `0x7ffea40000e0`.
4. `convertForAccess` → `read_plain_value` faults with inside_model=1, so `model_fault_handler` calls `_exit(139)`.

So TI-8 behaves as designed here. The remaining cause is that the model reads program memory for a
pending access whose page is gone. Status line 15 ("FIXED pending review") must not claim V8 T5;
open a follow-up for this:
- make convertForAccess / read_plain_value fault-tolerant (probe or report as the program's fault),
  or treat a fault there as a program fault of that thread.

Logs: the runs used `.gate55-*` scripts, since removed; the gdb trace is summarised above.

## Checked, no issue
- SIGCHLD from libmodel's own children: a program SIGCHLD handler gets no spurious SIGCHLD under
  `-x`, `-g` or `--window 3`. Base delivers spurious ones in all three, so ti8 fixes this.
- Signals from another process (child `kill(getppid(),SIGUSR1)` + sigsuspend): delivered.
- SIGSEGV handler doing a mutex and an RMW, then siglongjmp:
  - x == 13 as expected in ti8;
  - base reports bugs.
- pthread_kill + handler doing pthread_exit, siglongjmp or exit: correct under `-x20` and `-g`.
- libmodel's own uses: no handlers besides the fault handler.
  - timers are the program's ITIMER_REAL, saved and restored;
  - nest_wait handles EINTR;
  - session server uses a blocked mask plus signalfd.
- Perf: the per-action cost in switch_thread is one `model_sig_pending` load, `__builtin_expect` 0.

## Minors
- m1: a signal queued for a thread that keeps it blocked leaves model_sig_pending=1. Every action
  then pays for `model_sig_boundary`: an rt_sigprocmask syscall plus an O(threads) any_pending.
- m2: siglongjmp out of a handler delivered in model_sig_boundary leaks `act` (the ModelAction
  being switched).
- m3: pthread_create/thrd_create add an rt_sigprocmask syscall per creation, plus one in
  helper_thread. These are per creation, not per action.
- m4: `sem_wait` woken by a SIGALRM handler's `sem_post` is reported as a deadlock: the model sees
  every thread blocked, and real time never advances to the alarm. This is pre-existing (base is the
  same), but worth documenting with M1.

## Constraints (documented, acceptable)
- SA_ONSTACK is dropped, so a program handler meant to catch its own stack overflow (sigaltstack)
  cannot run.
- Delivery points are not explored.
- sigset and sigaltstack are not intercepted.
- A program fault inside a libmodel wrapper with inside_model set is reported as libmodel's.
