# L3 HHVM (facebook/hhvm, listed as meta/hhvm) — bring-up status

* Pinned SHA: `72fbaea19d64cb92fc9082b1dbe75a279567484b` (shallow fetch) in `src/hhvm`.
* Top atomic files (CSV `top_atomic_files`): `hphp/runtime/ext/sbcc/build/sbcc-local.cpp`
  (a build artifact path, see below), `hphp/runtime/base/concurrent-shared-store.cpp` (APC),
  `hphp/runtime/vm/jit/mcgen-translate.cpp`; §3.3 / `detail_top_files`:
  concurrent-shared-store.cpp, mcgen-translate.cpp, `hphp/util/slab-manager.h`, `hphp/util/address-range.h`.
* Status (2026-12-09): **blocked, not built.** No workload under protocol option (a) exists for any
  top component, and option (c) (the `hhvm` binary running a PHP workload) needs a full HHVM build
  whose dependency chain cannot be satisfied in the c11bench image tonight. Details below.
  Lib: lib-next would have been used (at last check: libmodel c11tester daf74de with the virtual clock, CDSPass 5a65185); nothing was compiled, so no rebuild is needed when lib-next changes.

## Workload search (protocol §2.6)

Option (a) needs an existing *multi-threaded* unit/stress test of the component.
* APC / `ConcurrentTableSharedStore` (concurrent-shared-store.cpp): `hphp/runtime/test/apc.cpp`
  (`TEST(APC, Basic/SetOverwrite/IncCas/...)`) is single-threaded. Under C11Tester the model starts
  at the first `pthread_create`, so a single-threaded test explores nothing.
* `mcgen-translate.cpp` (JIT worker threads, `joinWorkerThreads`, `waitForTranslate`): no unit test;
  only reachable from a running VM with the JIT on.
* `SlabManager` (slab-manager.h): `hphp/runtime/test/slab-test.cpp` `SlabManagerTest.tag_overflow`
  is single-threaded (one thread pushes/pops 65537 times). `address-range.h`: no test.
* `hphp/util/test/*` multi-threaded tests (job-queue, concurrent-slist, thread-local, coro,
  alloc-stack, extern-worker) do not exercise any top file.
* `sbcc-local.cpp` (rank 1 in the CSV, omitted from §3.3) is real source at the pinned SHA: the
  local compile driver of the `sbcc` build tool (`hphp/runtime/ext/sbcc/build/`, 44 atomic/memory_order
  tokens). It has no test; it is only run as a tool (`sbcc-build`) inside the HHVM build. Option (c)
  would be running `sbcc-build` with `maxLocal`=2 workers on a few systemlib sources, but the tool
  links `hphp_process_init` and all of `HHVM_WHOLE_ARCHIVE_LIBRARIES` (the whole runtime), so it has
  the same build blocker as `hhvm`.

So for HHVM only (b) (new harnesses, which I may not write) or (c) is possible.
* What a (b) harness would need: for `SlabManager`, 2–3 threads doing `tryAlloc`/`push_front`
  on one manager seeded with 2–3 slabs via `addRange`, asserting that no slab is handed out twice
  (contract: tagged-pointer Treiber stack); for `ConcurrentTableSharedStore`, 2–3 threads doing
  `set`/`get`/`eraseKey`/`cas` on overlapping keys with an initialized runtime (needs
  `hphp_process_init`, i.e. most of libhphp_runtime); for address-range.h, concurrent
  `allocate`/`tryAlloc` on one `RangeState`. All three still need `hphp_util` + folly built
  instrumented; the APC one needs the whole runtime.
* Option (c): `hhvm` server mode with 2 request threads running a PHP script that does
  `apc_store`/`apc_fetch` (APC) with the JIT on (mcgen-translate). Risks even if built: JIT-emitted
  machine code is not instrumented (atomics in the translation cache run outside the model),
  HHVM requires jemalloc arenas/huge pages, and it installs its own signal handlers.

## Build blockers (why option (c) was not attempted tonight)

The CMake build now expects every Meta dependency from `getdeps` (`build/oss_build.sh`):
boost, blake3, folly, fizz, wangle, mvfst, fbthrift, proxygen, ragel, systemd, mcrouter, plus
fb-mysql 8.0.32, libdwarf, timelib, fatal headers; it also needs Rust (cargo, for hackc) and OCaml/opam
(hphp/hack). `oss_build.sh` installs system packages with apt and sudo.
Missing in the c11bench image (checked with dpkg-query): `opam`, cargo/rustc, `gawk`,
`python3-jinja2`, `zip`, `libdouble-conversion-dev`, `libaio-dev`, `libiberty-dev`, `libonig-dev`,
`libbpf-dev`, `libcap-dev`, `libre2-dev`, `re2c`, `libheif-dev`, `libc-ares-dev`, `liblmdb-dev`,
`libmemcached-dev`, `libxslt1-dev`, `libsqlite3-dev`, `libldap2-dev`, `tzdata-legacy`,
`libsodium-dev`, jemalloc, glog, tbb, zstd dev packages. Neither root nor apt is available in the
container, and the Dockerfile may not be edited. Building all of that from source with getdeps, then
HHVM itself (~1 M own LOC + ~3 M vendored), twice (native and instrumented, with folly and the
other Meta libs instrumented because the VM's threads spin on their atomics), at -j6 on a shared
machine, does not fit in tonight's budget; L6 ArangoDB and L2 YugabyteDB were done first because
they have option-(a) tests.

To unblock: add to the image `opam cargo rustc gawk python3-jinja2 zip libdouble-conversion-dev
libaio-dev libiberty-dev libonig-dev libbpf-dev libcap-dev libre2-dev re2c libheif-dev
libc-ares-dev liblmdb-dev libmemcached-dev libxslt1-dev libsqlite3-dev libldap2-dev tzdata-legacy
libsodium-dev libjemalloc-dev libgoogle-glog-dev libtbb-dev libzstd-dev` (and probably
`libfolly-dev`-era Meta libs via getdeps), then run `build/oss_build.sh` with
`HHVM_OSS_WORK_ROOT=/home/bdemsky/mc/benchmarks/src/hhvm-oss`. Then decide between (b) harnesses
for SlabManager/APC (frozen by a separate session) and (c).

## Executions, findings, tool problems
None (nothing built or run). No C11Tester problem found for HHVM.

## What remains
Everything: image packages, dependency build, HHVM build (native + instrumented), and a (b)/(c)
decision by the lead.
