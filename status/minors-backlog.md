# Minors backlog (for the large review at the end of the hybrid effort)

Policy (user, 2026-12-11): one gate review per diff; only majors are fixed during the effort. Minors go here, one line each, with a pointer to the gate report that has the details.

## From gates already merged
- gate9 M1: `spuriousCount()` scans the whole graph on every weak CAS; keep a running count (review/gate9-wbudget.md).
- gate10b A: Go-style auxv walkers see an empty auxv after the guard is removed (review/gate10-hyb1.md).
- gate10b B: the zeroed guard appears as about 30 empty entries in /proc/self/environ.
- gate10b D: the trace-hash key of argv/env strings changes when a variable is inserted before it (document).
- gate12: shadow memory grows at 8 B per byte for huge memops; the >62-thread memop gives expanded records (review/gate12-memop.md).
- TI-14: relaxed RMWs look quadratic. TI-16: jemalloc preload. TI-17: iris lfringbuffer. TI-20: libmodel memcpy binds to the program's (beyond what step 2 fixes). See tool-issues.md.

## Step 2 (hyb2-ctrl), gate 11c leftovers
(to be filled from the author's report)

## Gate 13 (fix11-misc, merged), minors 1-8 (review/gate13-misc.md)
- on_exit handlers and thread_local destructors don't run at a thread's exit().
- -g: a thread's exit after main returned runs pre-model static destructors; a sentinel handler would stop that.
- Two threads exiting at once: status attribution (`exit_status` is a single static).
- The exit status is not masked with & 0xff.
- quick_exit from a thread ends the run silently (rc 0).
- -g executions bounded after an exit are counted as complete.
- Fd visibility: close() on a runtime fd returns 0; the runtime fds show in /proc/self/fd; F_DUPFD skips them; RLIMIT_NOFILE lowered mid-run.
- With RLIMIT_NOFILE < 64 the old placement is used (not documented).
