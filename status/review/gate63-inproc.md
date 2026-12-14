# Gate 63: branch inproc (TI-61, in-process restore for -g)

Reviewed `git diff next..inproc` (94eb4f3) in wt-inproc, built libmodel.so as found (not rebuilt).
Repros are in status/review/gate63-repros/. Build them like run.sh's C tests, add `-DLOGF='"<path>"'`, and run with `C11TESTER="-g --restore=..."`.

## Majors

### M1. `--restore-check` never compares a trace hash unless `--trace-hash` is also given
model.cc calls `init_trace_hash()` when `restorecheck > 0`, but `ModelExecution::take_step` only calls `hash_action` when `params->tracehash` is set (execution.cc ~4770). Without `--trace-hash` the hash is always 0, so the check compares only the outcome string (complete/buggy/pruned) and the execution number. A restore error that changes the trace but not the outcome passes.

Repro: gate63-repros/files4.c.
- `-g --restore=inproc --restore-check=1` reports 3 mismatches out of 4. Every hash prints as `0000000000000000`, and execution 4 (complete vs complete) is missed.
- Adding `--trace-hash` reports 4 out of 4 with real hashes.

Consequence: the author's "inproc + C11TESTER_RESTORE_CHECK=1: no mismatch anywhere" over run.sh was only an outcome comparison. It needs to be redone after the fix.

Fix: hash when `params.tracehash || params.restorecheck > 0`, for example with a separate `hash_on` flag, without changing what `--trace-hash` prints.

### M2. EFAULT from unwrapped kernel writes silently changes program behaviour
Confirmed in both directions:
- Direct calls: `stat()` and `uname()` into a page of a large (>256 KB) .bss array, and `stat()` into a pre-snapshot heap block, return -1 with errno 14 in in-place executions. They return 0 in fork mode.
- glibc-internal reads: stdio on a buffer in such a page (`setvbuf`), where `fgets` → internal `__read` → EFAULT, gives `fgets == NULL`. The `read` wrapper does not help, because glibc's internal read does not go through the PLT.

Repros: gate63-repros/files4.c (stat/uname/heap stat) and gate63-repros/fread.c (stdio).
- Fork mode: 3 executions, all calls succeed.
- inproc: 5 executions, with failures in every in-place run.

How common it is:
- Every kernel write into a not-yet-hot page of a large baseline region triggers it. That means large program .data/.bss arrays, and pre-snapshot heap or mmap regions over 256 KB.
- Calls that hit it: the stat family, uname, getdents, readlink, getcwd, getrusage/times/sysinfo, recv*, getsockopt, ioctl, wait4's status, any glibc-internal read (stdio, ifstream), and raw `syscall()` numbers on sysfutex's allow-list that have output buffers (getrandom, clock_gettime, gettimeofday, getcpu).
- Calls that do not hit it:
  - Thread-arena mallocs (new mappings, unprotected).
  - The stack and small regions.
  - Main-arena growth, which moves brk and so makes the worker dirty.

  So typical small tests pass. I/O-heavy benchmarks with big static buffers will diverge silently, and the check only flags them with M1 fixed.

Fixes:
- Retry-on-EFAULT can only work in wrappers. glibc-internal calls never come back through libmodel, so it is not a general fix.
- General option A: drop mprotect. Track writes with soft-dirty (`/proc/self/clear_refs` = 4, then `/proc/self/pagemap` bit 55), or with `PAGEMAP_SCAN` plus `UFFD_FEATURE_WP_ASYNC`. Kernel writes are then tracked, not refused. Restore the dirty pages from a baseline copy, or with `process_vm_readv` from the waiting snapshot process, which still holds the original memory. This also removes the SIGSEGV-handler dependence (open items 2 and 3).
- General option B: a seccomp `RET_TRAP` filter in the worker only, for syscalls with output buffers. The SIGSYS handler makes the buffer hot and reissues the call.
- Stopgap: make the program's own writable segments hot from the start whatever their size, and add `inproc_touch` to the raw-syscall allow-list cases. Even with that, keep `--restore=inproc` opt-in and documented as unsound for such programs.

## Answers to the other questions (no major found)
- **Q1, restore completeness:** small regions (libc/ld.so/libstdc++ .data/.bss, malloc state, stdio FILEs, errno, atexit lists, locale) are not left unprotected. They are made hot at the baseline, so they are backed up and copied back every execution.
  - libmodel's own globals and heap are rw-p regions and are covered.
  - Parked threads' TLS is in the slot's stack backup. Their dtv is copied into a fresh calloc.
  - Main's TLS is in a protected region. rseq is excluded correctly.
  - dlopen'd libraries are new mappings, unmapped by `rewind_maps`. Their link_map state is in restored memory.
  - Repros (scratch tls2.c: `__thread` counter, `__libc_single_threaded`, a global counter, thread-arena malloc addresses) were identical in fork and inproc, with the check and `--trace-hash` both on.
- **Q3, unprotect before a program fork:** sound. `unprotect_all` sets dirty and `all_open`, the worker hands off after the execution, and no restore depends on pages written later. Parked helpers are not running. The root cause is still unknown.
- **Q5, interactions:**
  - Window and session runs are not pipelined, so `inproc_wanted` is false and they fall back to fork. fork-replay.sh: 58 passed, 0 failed.
  - Stops (TI-50) and the time limit use `fork_snap` (shared memory, not protected), and `real_timer` is re-armed in the prelude.
  - Fault probes go to `model_probe_fixup` after `inproc_fault` declines non-ACCERR faults.

## Minors
- `--restore=auto` is identical to `inproc`: `inproc_wanted` tests only `!= RESTORE_FORK`. Either document that or give auto a real heuristic.
- `rewind_main` drains all pending process signals with `rt_sigtimedwait`. A user SIGINT/SIGTERM that is pending (blocked) at that moment is lost, whereas fork mode keeps it in the parent. It is rare, because the handlers normally run at once.
- A raw `syscall(SYS_fork/clone)` from the program does not call `inproc_forked_child`. The child keeps protection and uses its private copy of Z, which works but is untested.
- The check is skipped with `--record` and samples only every Nth execution. Its definition of a match is outcome plus hash, so program output and file side effects are not compared.
- Any main-arena heap growth makes the worker dirty ("brk moved"). That costs performance only, but it is common for main-thread mallocs after the snapshot.

- With `C11TESTER_RESTORE` set, the in-place summary line prints only with `-v`, because of the `restoreenv` condition in `inproc_check_summary`. So the six inproc-*.c expectations of that line fail in the env-forced suite run. Either print the line regardless, or make the tests not depend on it.

## Runs
- run.sh in fork mode (CDSPASS lib-next): 1929 passed, 0 failed. The stop-run-* tests passed too.
- run.sh with `C11TESTER_RESTORE=inproc C11TESTER_RESTORE_CHECK=1`: 1923 passed, 6 failed. All six are inproc-{fds,fork,heap,mmap,signal,threads}.c, failing only because of the hidden summary line (last minor). The check log recorded no mismatches, but given M1 that was an outcome-only comparison.
- test/hybrid/fork-replay.sh: 58 passed, 0 failed.

# Re-check at 07b0e71 (uffd WP_ASYNC + PAGEMAP_SCAN, soft-dirty fallback)

## M1 and M2: fixed
- **M2 (EFAULT):** files4.c and fread.c (stat and uname into a large .bss and into the pre-snapshot heap, stdio into .bss) now match fork. That holds with both `C11TESTER_INPROC_TRACK=u` (uffd) and `=s` (soft-dirty): 3 executions, all calls succeed.
- **M1 (check hash):** with the check on, the check reports 0 mismatches with real hashes.
- **Suite:** `test/regress/run.sh test/regress/inproc-*.c`: 35 passed, 0 failed.
- **THP:** new repro thp.c, an 8 MB MADV_HUGEPAGE area (4 MB of THP present, 4 MB absent at the baseline, written in every execution) matches fork in both tracking modes.
  - Absent-at-baseline pages that are written are scanned as written and zeroed back, which is correct.
  - Partly written THPs are restored correctly.

## New-design gaps
**Major-candidate N1: pages swapped out at the baseline are restored as zeros.** No repro yet: `MADV_PAGEOUT` left the pages resident on this host, so this rests on code reading.
- `copy_baseline` and `wp_present` choose pages with `mincore`. For an anonymous page that is swapped out, mincore reports swap-cache residency only, which is usually 0. Such a page therefore gets no baseline copy and no write protection.
- uffd: the scan's `anyof = PRESENT|SWAPPED` matches its swap entry. With no uffd-wp bit, the entry counts as WRITTEN, so `restore_page` (no base) zeroes it at the first rewind. That loses the baseline content, even if nothing wrote the page.
- Soft-dirty: the page is zeroed the first time it is written.
- This needs memory pressure on the snapshot process. The host has 64 GB of swap and runs many parallel jobs, so it can happen.
- Fix: select pages with `PAGEMAP_SCAN` (`PAGE_IS_PRESENT|PAGE_IS_SWAPPED`) or with pagemap bits 63/62 instead of mincore. Copy those pages (reading swaps them in) and write-protect them.

**Minors:**
- Unwrapped `MADV_DONTNEED` on a baseline page (glibc's `shrink_heap` on an arena that existed at the baseline, via the internal `__madvise`):
  - The page becomes non-present, so the scan skips it and it stays zero.
  - It is not caught, because statm does not change.
  - It is unlikely in practice: program threads get new arenas and never exit. A cheap guard would be to also scan for `!PRESENT` pages that have a base copy, and restore them.
- io_uring/AIO: writes are tracked, because the async WP fault is resolved for kernel-mode faults too. A request still in flight at the rewind (its ring fd is closed, but the I/O completes) can write after the restore. Make a program `io_uring_setup` or `io_submit` mark the worker dirty.
- Ranges grown during a worker's life: the regions are fixed at the baseline.
  - brk growth makes the worker dirty, and new mmaps are unmapped.
  - A grown main stack's new part lies outside every region, and `rewind_maps` munmaps it (harmless).
  - No gap found.
- Program fork with uffd registered: the child loses the uffd flags and uffd-wp PTE bits (no `EVENT_FORK`), and the parent is already dirty. No gap.
- Q3, a hot page that is later unmapped or remapped:
  - Wrapped munmap/mmap(FIXED)/mremap/mprotect make the worker dirty.
  - An unwrapped unmap changes statm, which `rewind_maps` turns into dirty.
  - Only an unwrapped same-size replacement of a baseline mapping escapes. The new VMA is unregistered, so its present pages scan as written and are restored, but its absent pages stay zero. That is the same class as the DONTNEED minor, and rare.
