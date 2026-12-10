# Gate 8: fix8-atfork (aa31cdc on next bc58677): review

Verdict: **one major (regression): a tool crash after dlclose.** Everything else checked is fine.
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate8/
(b.sh is a copy of gate6b/b.sh that writes its executables here.)

## MAJOR 1: a library unloaded by dlclose leaves stale handlers, and the next program fork segfaults

glibc never calls the runtime's `__unregister_atfork`. On dlclose, the DSO's
`__do_global_dtors_aux` calls `__cxa_finalize(__dso_handle)`. Inside libc that
calls libc's own hidden `__unregister_atfork` (stdlib/cxa_finalize.c:120), so the call never goes
through the PLT. The handlers stay in `atfork_list` and point into the unmapped
library. The next `fork()` calls `prepare`, which jumps to unmapped memory.
The `__unregister_atfork` override is effectively dead code, because glibc never
calls the exported symbol.

Reproducer: gate8/lib.c (libaf.so, whose constructor calls `pthread_atfork`)
and gate8/dl.c (dlopen it, dlclose it, then fork):

```
native:                    OUT ok   exit 0
wt-next  -x1:              OUT ok   exit=0
wt-fix8-atfork -x1:        Segmentation fault (core dumped)  exit=139
wt-fix8-atfork -g:         Segmentation fault (core dumped)  exit=139
gdb: #0 0x00007ffff7e83060 in ?? ()   (libaf.so's pre, now unmapped)
     #1 fork () at pipe.cc:506
     #2 main () at dl.c:11
gdb break __unregister_atfork: only hits ./posix/register-atfork.c:82 (libc's),
     called from __cxa_finalize (./stdlib/cxa_finalize.c:120); pipe.cc's is never reached
```

Suggested fix: interpose `__cxa_finalize` as well. A DSO calls it through its PLT,
so the call reaches the runtime. The wrapper drops the entries with `dso == d`
when `d != NULL`, then calls the real `__cxa_finalize`. I checked this with an
LD_PRELOAD shim (gate8/cxaf.c, which calls the runtime's `__unregister_atfork`
from a `__cxa_finalize` wrapper). With the shim, dl.c gives `OUT ok` and exit 0
under both -x1 and -g. Also add dl.c and lib.c as a regression test, with the
test building the .so through its CFLAGS.

## Checked, no problem

- **Libraries that register at load time.** libaf.so linked as DT_NEEDED
  (gate8/ld.c) registers before the model exists. The registration reaches
  the runtime's list. With -x3 and -g, prepare, parent and child each run
  exactly once per program fork and never on the model's snapshot forks. On
  wt-next the handlers also ran on every snapshot fork (the output shows an
  extra pre/par/chi triple per execution).
- **libstdc++, libcrypto.so.3 (OpenSSL 3) and libjemalloc.so.2.** With all
  three linked, gdb sees no `__register_atfork` calls at all, so nothing
  changes for them.
  - gate8/lib3.c (malloc in a thread and around fork, RAND_bytes in the
    parent and the child) passes under -x10 on both trees.
  - Under -g, the SSL and SSL+jemalloc variants time out on **wt-next as well**
    (one wt-next run gave a segfault at 0x8 plus a false "Deadlock detected").
    The JE -g run also hit the 60 s timeout on the fix8 tree. JE -g on wt-next
    was not run, and I did not separate any of these timeouts from fork itself.
    TruSt with these uninstrumented libraries is a problem that predates this
    change and is not caused by it.
- **Fork before the model, and pthread calls in handlers.** gate8/af2.c
  covers three cases:
  - a constructor that registers a lock or unlock handler and forks before
    `main`;
  - a child handler that locks and unlocks a mutex;
  - a fork from a non-main thread while another thread uses the mutex.

  It reports buggy 0 under -x20 (20 executions) and -g (7 executions), and
  shows no accumulation of registrations across executions.
- **gate6b/af.c (the original bug).** Buggy 0 under -x10, -g and "-x 3", and no
  orphans.
- **system, popen and posix_spawn.** On glibc 2.43 these spawn through clone
  or posix_spawn and run no atfork handlers natively. The runtime's wrappers
  do not call `fork()`, so nothing changes. `vfork` maps to `fork()`, so it now
  runs the runtime's handlers. Before this change it ran them through libc's
  fork, and POSIX allows vfork to be fork, so this is no regression. glibc's
  internal fork in `daemon()` bypasses the wrapper. That predates this change.
- **A handler that calls fork** recurses natively too, so I did not test it.
- **Orphans.** None remained after any run, including the segfaulting and
  timed-out ones. I checked with `ps` for the user.
- **Regression suite.** `test/regress/run.sh` with lib-next's libCDSPass.so
  gives 480 passed and 0 failed.

## Triage (coordinator, 2026-12-10)
dlclose major confirmed (exit 139 vs OUT ok), fixed in 520b3f1; verified by me on merged next 458bfd9:
dl.c OK under -x1 and -g; regress 515/515. Pushed; lib-next runtime updated.
