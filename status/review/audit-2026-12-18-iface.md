# Interface/runtime audit, 2026-12-18 (codexfix d43013c)

Scope: session/window/scene/script/trace, the `--result-file` writer, inproc/snapshot/signals/vpid/entropy/sysfutex, the stop and time-limit paths in model.cc, python/c11t, and the agent docs. Items already in codex-fixlist.md are left out.

Every finding was reproduced on my own build of d43013c (a detached worktree; the shared wt-codexfix tree was being edited during the audit). Repro programs and scripts are in
`/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface/` (`build.sh SRC OUT` compiles with lib-next's CDSPass. It pointed at my build of d43013c, which I have removed, so point `C` in build.sh and `env.sh` at a build of d43013c before rerunning).

## Major

### M1. A program can write stray session replies, and the reply stream then stays out of step
- **Where:** pipe.cc:907 `write`, :1108 `read`, :1124 `writev` (and send/sendmsg). The model's own descriptors (`model_internal_fd`, common.cc:116) are protected only against close/dup2 (pipe.cc:324, :371, :397). Reads and writes still reach them.
- **Effect:** a program that writes to a stale or garbage descriptor reaches the session socket. A use-after-close descriptor is exactly what a concurrency bug produces. The write lands on the socket as a reply. The client takes the stray line as the answer to its next command, and every later reply is one command late. A program read on that descriptor can likewise consume commands. This affects one-shot `c11t.Session` and persistent `c11t.start`/MCP alike. The `--result-file` channel is not affected.
- **Repro:** `stray.c` writes `{"ok":true,"cmd":"random","runs":20,"complete":20,"buggy":0,"stray":1}\n` to fds 3..1023, then runs a racy assert (it fails in about half the executions).
  ```
  s = c11t.Session('./stray', seed=1, lib=LIB); s.cmd('random 20')
  -> {'ok': True, 'cmd': 'random', 'runs': 20, 'complete': 20, 'buggy': 0, 'stray': 1}
  c11t.start('./stray', ...).run_random(20) -> same, with 'job': 1
  C11TESTER='-x 20 --result-file=r.json' ./stray -> r.json: buggy 9 (the truth)
  ```
- **Fix:** in the fd model's read/write/readv/writev/send*/recv*/sendfile/splice wrappers, when the call comes from the program, return -1/EBADF for `model_internal_fd(fd)`, as close already does. Additionally, tag each reply with a per-command sequence number or nonce, and have the client check it.

### M2. `--restore=inproc` does not rewind CPU affinity, nice, scheduler policy or personality, so it reports bugs that do not exist
- **Where:** inproc.cc:1296-1343. The deny-list (`DIRTY_IF_PROGRAM`) covers alarm, setitimer, timer_create, sigaltstack, setrlimit, prlimit and prctl. It has no wrappers for `sched_setaffinity`/`pthread_setaffinity_np`, `setpriority`/`nice`, `sched_setscheduler`/`sched_setparam`/`sched_setattr` or `personality`. The worker keeps that state into the next execution it runs in place, and `inproc_dirty` is never called for it.
- **Effect:** in a -g run, a later execution sees the state an earlier one set. The run ends `complete` with a bug that fork mode does not find, and with no loss. If the state changes the atomic events instead, the run gets a `replay` loss and ends `incomplete` where fork mode is exhaustive. `--restore-check` catches it (`1 mismatches`), but only when it is enabled.
- **Repro:** `ip4.c` and `ip5.c`. Each does `atomic_store(&x,0)`, sets `leak` from the current setting, changes the setting, runs a two-thread race and then `assert(!leak)`.
  ```
  AFF=1  C11TESTER_RESTORE=fork   C11TESTER=-g ./ip4 -> complete, executions 2, buggy 0
  AFF=1  C11TESTER_RESTORE=inproc C11TESTER=-g ./ip4 -> complete, buggy 1 "assertion ip4.c:15" (first_execution 2), losses {}
  NICE=1 (setpriority)                              -> same
  P=s ./ip5 (sched_setscheduler SCHED_IDLE)         -> same
  P=p ./ip5 (personality UNAME26)                   -> same
  PROBE=a ./ip3 (affinity changes the atomics)      -> inproc: "replay mismatch", status incomplete, losses {replay:1}; fork: complete
  ```
- **Fix:** add `DIRTY_IF_PROGRAM` wrappers for these calls, and for `syscall()` with the matching numbers in sysfutex.cc. Alternatively, save the values at baseline and restore them in `rewind_main`. An allow-list of syscalls known to be rewound would be safer than the current deny-list.

## Minor

### m1. A bug message cut in the middle of a UTF-8 character makes the result file unreadable, and the whole result is lost
- **Where:** model.cc:970 (`char one[160]` copies 159 bytes) and model.cc:938-952 (`res_esc` passes bytes 0x80 and above through raw). program.py `_read_result` then reads the file as strict UTF-8.
- **Repro:** put `bug.c` in a directory named with 40 `é`, build it with the regress flags (`-include genmc.h`, so `model_assert` reports the full `__FILE__` path), then call `c11t.run_random(prog, runs=20)`. The result is `status='malformed'`, error `'utf-8' codec can't decode byte 0xc3`, and executions, buggy and bugs are all None. MCP reports an error. The file ends `...\xc3\xa9\xc3","first_execution":1`.
- **Fix:** cut at a UTF-8 boundary (back off over 10xxxxxx bytes), or escape bytes 0x80 and above as session.cc's `TextBuf::add_json` does. In `_read_result`, read with `errors='replace'`.

### m2. MCP `program_random` returns at most 10 bugs and gives no count of the rest
- **Where:** mcp.py:331 sends `'bugs': r.bugs[:10]` and does not forward `bugs_more`.
- **Repro:** `many.c` has 14 distinct asserts. `Server(lib).call_tool('program_random', {'program': './many', 'runs': 2000, 'seed': 5})` returns 10 bugs and no `bugs_more`. `c11t.run_random` on the same run gives 14.
- **Fix:** send `bugs_total` (len) plus the runtime's `bugs_more`, or send them all and let `_shrink` page them.

### m3. A whitespace in TMPDIR breaks one-shot randomized execution and sessions, and the error blames the build
- **Where:** program.py:311, session.py:154 and server.py:417 join paths into `C11TESTER` with spaces, and the runtime splits that variable on spaces. `start()` refuses a `dir=` with whitespace, but nothing checks the TMPDIR-based paths.
- **Repro:** with `TMPDIR="/x/t sp"`, `c11t.run_random(prog)` returns `no-checker-result`, "is it built with CDSPass and linked with libmodel?", while the output says "bad C11TESTER options". `c11t.Session(prog)` fails with "the program did not connect".
- **Fix:** refuse a whitespace path with a clear error, or create the temporary directory under a known whitespace-free root. Also report "bad C11TESTER options" when the output shows it.

### m4. MCP ignores `notifications/cancelled`
- **Where:** mcp.py:241 drops every notification.
- **Repro:** `cancel.py` cancels `program_random` (timeout 12) 2 s after starting it. Four seconds later the run's processes are still alive. The run ends only at its timeout, and the response is still sent, about 10 s after the cancel.
- **Fix:** keep the request id to Popen mapping. On cancel, `killpg` the run (and `cancel` a session job), and do not send the response.

### m5. The agent guide's quick start crashes on any failed run
- **Where:** doc/agent-guide.md:121 calls `r.conflicts.top(5)`, but `r.conflicts` is None whenever the run did not complete normally (no-checker-result, launch-failed, timeout before a map).
- **Repro:** `c11t.run_random('/bin/true', runs=10, seed=1)` followed by the snippet's print raises `AttributeError: 'NoneType' object has no attribute 'top'`, before the status it was meant to show.
- **Fix:** print the status first and guard with `if r.conflicts:`, or make `.conflicts` an empty ConflictMap.

### m6. test/regress/stop-run-grace.c is timing-dependent and fails under load
- **Where:** stop-run-grace.c:13. The loop of 6e10 empty-asm iterations takes about 11.3 s natively, while the test expects it to outlive the 1 s limit plus the 10 s grace.
- **Repro:** it failed once in my plain run of the stop-*/script-*/exit-* subset ("Total executions: 1", no abandon line) and passes when run alone (11.0 s). Not in fixlist #19.
- **Fix:** make the loop effectively unbounded, e.g. `for(;;) __asm__ volatile("");` with a volatile exit flag, or 1e12 iterations.

## Checked and found sound (no report)
- Result file: counts under fork and inproc, races (`race_executions`), `program_exit`, segfaulting executions, SIGINT (`stopped`, 130), time-limit abandon (`incomplete`, `--time-limit`), and no tmp leftovers after Python randomized execution with a timeout.
- Persistent sessions: SIGTERM and SIGKILL of the program mid-job leave no processes, registry entries or session dirs; stop cleans up.
- inproc rewinds the process name, rlimit (set before the snapshot), signal handlers, umask, cwd, fixed mmaps, the heap, globals, TLS, sigmask, environment, eventfd and O_APPEND. Timers, prctl, raw syscalls and fork correctly mark the worker dirty. Entropy and pid are the same in fork and inproc.
- A program that closes every fd (close and close_range) does not break randomized execution or sessions.
- Regress under my build: session-* (59 files), stop/inproc/sig/exit/timeout/script (66), and fd/futex/sem/cond/ti54 plus rwlock/dl/nodl/collect/memop/ext/prim under `C11TESTER_RESTORE=inproc C11TESTER_RESTORE_CHECK=1` all pass, apart from m6. Hybrid codex-review.py, agent-interface.py and model-results.py pass when TMPDIR is short.
