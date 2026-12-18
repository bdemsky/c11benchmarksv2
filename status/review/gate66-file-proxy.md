# Gate 66: codex-file-proxy (f27b0ae, own changes = `git diff 03c586d f27b0ae`)

Reviewer: Claude (independent gate). Date 2026-12-18. Pass: wt-g65-llvm/build/libCDSPass.so.
Libmodel: wt-codex-file-proxy as built. Scratch: /home/bdemsky/mc/g65/rev66.

## Verdict

**NOT READY TO MERGE. There are 3 majors.** Inside the supported subset the proxy is correct and deterministic. Order exploration, isolation between executions, fork vs in-process agreement, replay and the cost claims all checked out (see "Verified"). The problem is the subset boundary. Several common libc entry points on proxied descriptors or names bypass the proxy. The program then gets results Linux would not give, and the run still reports "exhaustive" with exit 0. The doc's own rule is "Unsupported calls must invalidate the file coverage claim". Separately, `--reduce-locks` loses a reachable assertion and still claims exhaustive coverage.

Reproduce everything with `status/review/gate66-repros/run.sh SCRATCH_DIR`. It builds into SCRATCH_DIR and runs in SCRATCH_DIR/w with `ulimit -v 8000000`. The build is `build.sh` (the clang++-21 command from the brief, plus `-I.../include`).

## Majors

### M1. Data-path calls on a proxied fd silently bypass the proxy
A proxy fd is a real `/dev/null` descriptor. Any data call that is not interposed therefore reads EOF or discards writes, and nothing stops the run.

- **`__pread_chk` / `__pread64_chk`** (`pread` under `-D_FORTIFY_SOURCE`, the default in many distro and package builds) are not interposed. `fort.cc` with `-D_FORTIFY_SOURCE=2` and a non-constant length gets `pread n=0 []`. Linux gives `2 [AB]`. Unfortified gives `2 [AB]`.
  - `__read_chk` currently works, but only by accident. Its call to `read` passes through `FILE_PROXY_APP()`, whose caller check `model_pc_is_libmodel(__builtin_return_address(0))` would reject a call made from libmodel. Make `__read_chk` call the proxy directly.
- **`pwritev`**: returns 2, the data is dropped, and a later `pread` returns the old `AB` (`gaps v`).
- **`preadv`**: returns 0 (`gaps p`).
- **Not proxied**: `pwritev2`, `preadv2`, `copy_file_range`, `sendfile`, `splice`, `fallocate`, `posix_fallocate` (ENODEV) and `ioctl`.
  - `copy_file_range` and `sendfile` return -1 (`gaps c`, `gaps f`).
  - `posix_fallocate` returns 19 and the size is unchanged (`gaps l`).
- In every case `-G` prints `TruSt coverage: exhaustive within the configured model and bounds.` and exits 0.
- **Fix:** interpose these calls and stop, or proxy them. Better, make the "unknown use of a proxied fd" check structural: stop on any non-proxy syscall that reaches a reserved fd. Do not depend on enumerating wrappers.

### M2. Namespace and metadata observations see the host tree, not the proxy state
After proxy-only changes, these calls report the host state and do not stop:

- `fstatat`, `newfstatat`, `statx`
- `faccessat`, `euidaccess`
- `opendir`, `readdir`, `scandir`, `std::filesystem::directory_iterator`
- `readlink`, `realpath`

Repros:
- `gaps s`: after a proxy create plus write, `fstatat` gives -1, where Linux gives `0 size 5`.
- `gaps a`: after a proxy `unlink`, `faccessat` gives 0, where Linux gives -1.
- `gaps d`: after a proxy create plus unlink, `readdir` shows `data` and not `newfile`. Linux shows the reverse.

The proxy stops `stat`, `lstat` and `access`, so these siblings are an inconsistent gap. Directory listing matters for the motivating workload: RocksDB `GetChildren` uses `opendir`/`readdir`. Fix: stop on these (at least for `AT_FDCWD` and relative names) while the proxy is on.

### M3. `--reduce-locks` misses a reachable assertion and claims exhaustive
`lockred2.cc` has two workers. Each runs `lock(m); lib_append(buf, c); unlock(m)`, where `lib_append` is a routine compiled without the pass (`lockred_helper.cc`), standing in for any prebuilt library.

- `-G`: 2 executions, `OUT ab` / `OUT ba`, 1 buggy.
- `-G --reduce-locks`: `independent lock phase, one representative`, 0 buggy, "exhaustive".

`independent_lock_phase()` treats "no plain write" as "`model->plain_writes` unchanged". Uninstrumented and native writes never update that counter. `lock_phase_access()` is also never called for plain accesses; its only callers are inside lockreduce.cc. Without the reduction, ordinary `-G` explores both acquisition orders and finds the bug, so the reduction is what loses it.

The flag is opt-in and experimental. It still prints a full coverage claim, so it should not merge as is. Options:
- Reject the phase if the worker calls any uninstrumented code inside the section. The pass may already mark this through call-site hooks; otherwise require `--assume-instrumented`.
- Or drop "exhaustive" whenever `lock_reduced` is set.

## Minors (8)

1. **mkstemp/tmpfile/opendir write or observe the host before the stop.** `mkstemp` creates `tmpXXXXXX` in the input tree. The run then stops at `write` with the misleading reason "inherited regular file (open it by name)" (`streams k`). The host is no longer immutable, so later executions import a changed tree. Fix: interpose `mkstemp*`, `mkostemp*`, `tmpfile` and `opendir` and stop before libc acts.
2. **keep-helpers growth.** Random with `--restore=inproc` (and `auto` where PAGEMAP_SCAN exists) now parks every finished helper. A program that creates and joins 100 threads in sequence aborts with "cannot create the thread for thread 90 ... raise the address-space limit". The run ends with exit 1 under `ulimit -v 8000000`, where `--restore=fork` handles 2000 (`helpers 100`).
   - This is documented in scripts.md and matches the existing `-g` in-process behaviour. It is new for random.
   - Suggest falling back to fork for the worker after N parked helpers, rather than aborting the run.
   - Replaying old scripts (no `keep-helpers`) under inproc runs normal joins, and the hash matches. Scripts that require keep-helpers replay in fork, and the hash matches. Both are OK.
3. **File I/O never creates happens-before** (a relaxed RMW chain, by design: doc "Do not turn an ordinary file operation into an acquire/release"). A program that publishes plain data, then signals through a file, will get race reports that real Linux syscall ordering prevents. Say so in doc/file-proxy.md under supported patterns.
4. **Any C++ fence anywhere stops** all later file operations, in either order. The stop is clear. It excludes many lock-free libraries; document it.
5. **Valid operations return errors instead of stopping.** `lseek` SEEK_DATA/SEEK_HOLE returns EINVAL, where Linux succeeds. `copy_file_range` and `sendfile` errors are covered in M1. Errors outside the subset should stop, not return a non-Linux errno.
6. **stdin redirected from a regular file is not proxied.** fd 0-2 are exempt from `file_proxy_data_fd`. Fork children then share the kernel offset for `read(0)` across executions. This predates the branch but contradicts the header comment ("Never put data in a kernel object shared by a snapshot and its children"). At least document it.
7. **In-process cost needs `MALLOC_TOP_PAD_=1048576`.** The HANDOFF notes that default allocator settings force a fallback. The ~2.4 ms in-process claim is only true with that setting. Quote it next to the number, or set the pad automatically for in-process workers.
8. **Unexpected programs spawned by the program** (`system`, `posix_spawn`) see the host files and `/dev/null` fds. Not proxied, not stopped. Probably acceptable in scope, but worth one line in the doc.

## Verified (no issue found)

- **Order soundness.** `orders.cc` runs rename a→b, open b O_CREAT|O_EXCL and unlink a in three threads. `-G`, `-g` and 400 random runs give exactly the outcome multiset predicted by hand from the 6 Linux orders: ORU → (0,0,ENOENT,b=A); R-first → open EEXIST (x2); U-first and OUR → rename ENOENT, b empty (x3). There are no impossible outcomes. `-G` reports 6 complete and 6 pruned.
- **Shared description through `dup`, fd opened before the window.** In `win.cc`, `-G`, `--window 5`, `--window 5 --window-replay` and `--window 5 --restore=inproc` all give {A/B, B/A} with pos=2, and the window is exhaustive.
- **State leaks between executions.** `leak.cc` uses an O_APPEND file shared by two threads and a never-closed fd with an lseek(SEEK_END)+write log. Over 30 random executions, fork and inproc give identical fd numbers, contents and trace hashes (md5 of the hash list matches). `--restore-check=1` reports 29/29, 0 mismatches. The host file is unchanged.
- **Interposition that does work.** `fopen`/`ifstream`/`ofstream` stop clearly. The stops are counted: rc=2, "incomplete", and `-G` claims not exhaustive.
- **Cost claims.** `test/hybrid/rocksdb-roll.py` against src/rocksdb gives fork 3.383 ms, inproc 2.275 ms and inproc+restore-check 4.497 ms per execution. 111 completed scripts replayed in both open/rename orders. Window fork took 0.28 s and window replay 1.27 s. The claims hold (with MALLOC_TOP_PAD_; see minor 7).
- **Native trees.** `python/c11t/tree.py` was code-read: each trial gets a fresh `cp -a` copy, symlinks and specials are rejected, and witnesses live outside the tree. No issues found.
