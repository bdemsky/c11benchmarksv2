# C11Tester paper benchmarks: build and run area

Selection protocol and program list: ../c11tester/doc/benchmark-selection.md
(frozen in c11tester commit 5c68b3e before any tool run).

* `src/<name>`: checkouts at the protocol's pinned commits.
* `deps/`: header-only dependencies fetched by hand (Eigen 3.4.0).
* `bin/cc`, `bin/c++`: compiler wrappers (clang-21 + CDSPass + libmodel).
  `C11TESTER_PLAIN_SKIP=<regex>`: sources matching it get no race
  instrumentation of plain accesses (atomics still instrumented).
  `C11TESTER_NATIVE=<regex>`: sources matching it get no instrumentation.
* `bin/dk <cmd>`: run a command in the `c11bench` Docker image (Ubuntu
  26.04 like the host, all build dependencies; see docker/Dockerfile).
* `status.md`: per-program bring-up log.

Running notes:
* C11Tester captures the program's stdout per execution and prints it only
  with `-v`; use `C11TESTER="-v1 -x1"` to see it.
* The model starts at the first pthread_create (the snapshot is taken
  there); every execution replays from that point.
* Do not rebuild libmodel.so while runs are in progress.
