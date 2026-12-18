# Modification-order graph profile (MOPROF), OLD vs NEW libmodel (2026-12-09)

Builds (not rebuilt): OLD = `lib-prof-old/libmodel.so` (current tool + counters), NEW =
`lib-prof-new/libmodel.so` (+ index removing linear RMW-chain walks in CycleGraph). Selected with
`env LD_LIBRARY_PATH=<dir> C11TESTER_MOPROF=1` inside the container command (RUNPATH, so it
overrides; checked with `LD_DEBUG=libs`: `calling init: .../lib-prof-new/libmodel.so`).

Scripts: `scripts/moprof/job.sh NAME old|new` (one workload, all docker runs via
`scripts/halide/dkm`, i.e. bin/dk + --init + 16g cap), `jobs.txt` (run with
`xargs -P4 -L1 ./job.sh < jobs.txt`), `summarize.py logs` -> `table.md`. Raw logs:
`scripts/moprof/logs/NAME-{old,new}.log` (MOPROF lines, C11Tester summary, JOBEND rc/wall).
There is no seed option; both variants ran with identical options (randomized execution randomness differs).

Workloads (from status.md): halide-lw3 = thread_pool_lost_wakeup (kTrials 3), halide-lw40 =
bin/lost_wakeup40, halide-ka = keep_awake_small (HL_NUM_THREADS=4); tracy-client = test_small.c11
+ native server loop, tracy-capture = instrumented tracy-capture vs native test_small_i10 client;
brpc-pool = ResourcePoolTest.get_and_return_int_multiple_threads, brpc-sock =
SocketTest.multi_threaded_write (reduced), brpc-eq = ExecutionQueueTest.single_thread; katago =
20 processes × `-x1`, 2 search threads, gtp.in; fastllm-numas = numas_gguf_fallback_test,
fastllm-pool = alive_thread_pool_test (FT_NUMAS=1 FT_THREADS=4); blink = lock_test_small.elf;
lg-payload = `frame-timing-tests payload-gate`, lg-audio = audio-tests quiesce.

Shares are OLD means of per-execution inclusive percentages (nested; do not add).
Executions without a MOPROF line (brpc-sock: the F3 SIGSEGV executions) are not in the means.

| workload | execs old/new | Gcyc/exec OLD | NEW | speedup | process_read | wouldCycle | addNodeEdge | checkReachable | races old/new | [BUG] old/new | buggy execs old/new | rc old/new |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| blink | 100/100 | 0.1741 | 0.139 | 1.25x | 42.9% | 10.7% | 13.1% | 0.7% | 409/408 | 0/0 | 0/0 | 0/0 |
| brpc-eq | 100/100 | 0.1543 | 0.1567 | 0.98x | 11.4% | 0.2% | 0.2% | 0.1% | 3/3 | 0/0 | 0/0 | 0/0 |
| brpc-pool | 100/100 | 0.1566 | 0.1534 | 1.02x | 5.8% | 0.1% | 0.0% | 0.0% | 0/0 | 0/0 | 0/0 | 0/0 |
| brpc-sock | 91/95 | 0.1633 | 0.1612 | 1.01x | 7.8% | 0.3% | 0.3% | 0.1% | 6/4 | 9/5 | 9/5 | 0/0 |
| fastllm-numas | 50/50 | 2.677 | 2.658 | 1.01x | 0.3% | 0.0% | 0.0% | 0.0% | 0/0 | 0/0 | 0/0 | 0/0 |
| fastllm-pool | 100/100 | 0.6894 | 0.6888 | 1.00x | 21.0% | 1.3% | 0.5% | 0.7% | 0/0 | 0/0 | 0/0 | 0/0 |
| halide-ka | 5/5 | 107.2 | 3.624 | 29.59x | 97.2% | 49.0% | 47.5% | 0.2% | 0/0 | 0/0 | 0/0 | 0/0 |
| halide-lw3 | 100/100 | 0.125 | 0.05169 | 2.42x | 63.9% | 29.8% | 26.6% | 1.2% | 0/0 | 0/0 | 0/0 | 0/0 |
| halide-lw40 | 10/10 | 16.53 | 1.152 | 14.34x | 94.3% | 47.8% | 44.8% | 0.7% | 0/0 | 0/0 | 0/0 | 0/0 |
| katago | 20/20 | 1.768 | 1.748 | 1.01x | 11.1% | 0.3% | 0.1% | 0.1% | 0/0 | 0/0 | 0/0 | 0/0 |
| lg-audio | 100/100 | 0.00593 | 0.00622 | 0.95x | 6.4% | 0.7% | 1.2% | 0.6% | 0/0 | 0/0 | 0/0 | 0/0 |
| lg-payload | 100/100 | 0.0295 | 0.03062 | 0.96x | 71.2% | 33.9% | 51.1% | 0.7% | 0/0 | 0/0 | 0/0 | 0/0 |
| tracy-capture | 100/100 | 0.6323 | 0.5732 | 1.10x | 1.5% | 0.0% | 0.0% | 0.0% | 280/280 | 16/18 | 16/18 | 0/0 |
| tracy-client | 100/100 | 0.2397 | 0.2427 | 0.99x | 0.5% | 0.0% | 0.0% | 0.0% | 0/0 | 0/0 | 0/0 | 0/0 |

## Findings
* MO graph dominates only Halide's thread pool and Looking Glass `payload-gate` (and ~25% in blink).
  NEW removes it for Halide: lost_wakeup 2.4x, lost_wakeup40 14x, keep_awake_small 30x
  (keep_awake_small OLD 107 Gcyc ≈ 40 s/exec vs 3.6 Gcyc). The superlinear growth with kTrials
  (halide T8) is this cost. blink 1.25x, tracy-capture 1.10x.
* lg-payload spends ~85% in wouldCycle/addNodeEdge in OLD but NEW gives no gain (0.96x): its
  graph cost is not RMW-chain walks. Open: profile what it walks.
* Elsewhere (brpc, KataGo, fastllm, tracy client, lg-audio) MO is <2% and NEW changes nothing
  (0.95–1.02x, noise; LG executions are only 6–30 Mcyc).
* Reports: no difference beyond randomness. brpc-sock F3 SIGSEGV 9/100 OLD vs 5/100 NEW (Fisher
  p≈0.41; earlier 11/200); tracy-capture deadlock reports 16 vs 18 (p≈0.85; earlier 21%); same
  race counts (blink 409/408, tracy-capture 280/280, brpc-eq 3/3, brpc-sock 6/4). All jobs rc 0.

## Lead's correction (2026-12-09)

Looking Glass `payload-gate` is time-bounded: executions do not get shorter, they do more work.
OLD performs ~1,200 `process_read` calls per execution, NEW ~10,000 in about the same cycles,
so NEW is ~8x faster per operation there, and the MO share drops from ~85% to ~25%. It is not
an "open" case.
