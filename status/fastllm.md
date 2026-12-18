# M5 fastllm (ztxz16/fastllm) — bring-up status

* Pinned SHA: `dd61409eceaaff9ab16c9964ce2359e4e5582b1b` (shallow) in `src/fastllm`.
* Top atomic files (CSV `top_atomic_files` order): `models/qwen3_5.cpp`, `models/deepseekv4.cpp`,
  `devices/numas/numasdevice.cpp` (then diskdevice, multicudadevice, qwen4_exp_tp).
* Status: **CPU-only build works; numasdevice.cpp (top-3 #3) runs under C11Tester via existing
  tests.** The atomics of #1/#2 that survive a CPU-only build are reachable only by running a
  Qwen3.5 or DeepSeek-V4 model (multi-GB checkpoints), so there is no component-tier workload for
  them. Per the protocol this program is a replacement candidate (rule (c)); I only report it here.

## Do CPU-only paths exercise home-grown atomics?
`scripts/fastllm/cpu_atomics.py` preprocesses each file with its CPU-only compile command
(`USE_CUDA=OFF`) and counts the atomic-operation lines that survive:

| file | atomic lines | survive CPU-only | what they are |
|---|---|---|---|
| models/qwen3_5.cpp | 196 | 128 | mostly relaxed profiling/stat counters (`Qwen35Mtp*ProfileAggregate`, MTP speculative-decoding stats, lines 906-1190+). The CUDA-graph/TP-handoff atomics are compiled out. Needs a Qwen3.5 model to run |
| models/deepseekv4.cpp | 68 | 42 | dspark speculative-decoding calibration counters, best-latency CAS (9799-10717). Needs a DeepSeek-V4 model |
| devices/numas/numasdevice.cpp | 37 | 37 | CPU NUMA MoE scheduling: `MultiThreadDeepSeekV4NumasTaskQueueOp` (fetch_add task queue), `NumaWorkStealingOp` (acq_rel work stealing + completion flags), `ScheduleNumasMoeGemmQueue`, config once-flags |
| devices/multicuda/multicudadevice.cpp | – | not compiled | CUDA only |

All CPU work also goes through the home-grown `AliveThreadPool`
(`include/devices/cpu/alivethreadpool.h`: publish/done id handshake with acquire/release, pure
spin waits). It is not a top-3 file, but every CPU op uses it.

Runtime check (gdb, breakpoints on all `cds_atomic_*` in the instrumented
`numas_gguf_fallback_test`, callers counted): AliveThreadLoop 15112, ScheduleNumasMoeGemmQueue
1320, DoNumasMergeMOEOnCPU 742, ScheduleDeepSeekV4NumasMoeTasks 551,
MultiThreadDeepSeekV4NumasTaskQueueOp::Run 214, MultiThreadNumasMoeGemmQueueOp::Run 143, …
So the numasdevice.cpp atomics are exercised on the CPU path (script: `scripts/fastllm/atomics_callers.gdb`).

## Build (scripts in `scripts/fastllm/`)
```
bin/dk scripts/fastllm/build.sh native numas_gguf_fallback_test cpu_gguf_moe_decode_test alive_thread_pool_test
C11TESTER_PLAIN_SKIP='src/fastllm/src/devices/cpu/' bin/dk scripts/fastllm/build.sh c11 numas_gguf_fallback_test cpu_gguf_moe_decode_test alive_thread_pool_test
```
`build.sh`: CMake/Ninja Release, `-DUSE_CUDA=OFF -DUSE_NUMAS=ON -DUNIT_TEST=ON`,
`--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15` (the container's gcc-16 has no
libstdc++-16-dev, see brpc.md).
* PLAIN_SKIP `src/devices/cpu/`: CPU GEMM/quantization kernels. They have no atomics, and the
  data they touch is per-thread slices. Atomics stay instrumented. numasdevice.cpp and the
  thread-pool header (inlined everywhere) are fully instrumented.
* No NATIVE exceptions.

## Workload (option (a): the project's own CPU unit tests, unmodified)
Run: `scripts/fastllm/run.sh c11|native TEST EXECS TIMEOUT` (sets `FT_NUMAS=1 FT_THREADS=4` as
the ctest entry does; `-v2`, because executions with the spinning pool workers still alive are
never "complete").

| test | component | execs | instr. s/exec | native s/run | result |
|---|---|---|---|---|---|
| numas_gguf_fallback_test | numasdevice.cpp MoE (MergeMOE on the "numa" device, IQ4_XS fallback, decode/prefill) + AliveThreadPool | 500 | 0.75 | 0.026 | 500 PASS, no reports |
| alive_thread_pool_test | AliveThreadPool resize/shutdown | 500 | 0.19 | 0.13 | 500 PASS, no reports |
| cpu_gguf_moe_decode_test | numas MoE decode slices | – | – | 23 | not run under the model: fails natively, see F1. It is also large (8×2×3 configs × 12 passes) |

Logs: `scripts/fastllm/logs/`.

## Findings
* No C11Tester reports (races, assertions, deadlocks) in 1000 executions.
* F1 (native, not from C11Tester): `cpu_gguf_moe_decode_test` fails deterministically natively,
  6/6 runs: `FAIL: decode differs from serial reference` after 34 PASS configs, on this AVX2-only host
  (`logs/native_moe_decode_*.txt`). It is probably a numerics/ISA issue. Not investigated.

## Tool problems
None specific to fastllm. The spinning pool workers (pure `while(load(acquire)!=x){}` loops)
work in randomized mode. The caveats are the same as brpc/halide: executions never complete while
workers spin, so `-v1` shows nothing.

## What remains
* qwen3_5.cpp / deepseekv4.cpp: only a model-level workload (canned inference with real
  checkpoints) would reach their CPU-path atomics, and those are mostly statistics counters.
  Recommend replacement under rule (c), or accept the component tier on numasdevice.cpp plus
  AliveThreadPool. A harness (option (b)) for `NumaWorkStealingOp` would need 2-3 workers with
  fake `MultiThreadBaseOp` tasks and would check that each task runs exactly once.

## Rerun 2026-12-09 (tool e142e53)
Tool now includes 50d7da7 (free/realloc forget model state), 4f58438/93bbe49 (stale condvar
waiter; libc getopt_long), e142e53 (converted plain stores get the thread's clock vector) and the
CDSPass change (stores to fields of escaping stack objects instrumented). libmodel.so and the
plugin were not rebuilt by me.

Rebuild of the instrumented tree (all objects, because the pass changed):
```
cd src/fastllm/build-c11 && ../../../bin/dk ninja -t clean
C11TESTER_PLAIN_SKIP='src/fastllm/src/devices/cpu/' bin/dk scripts/fastllm/build.sh c11 numas_gguf_fallback_test cpu_gguf_moe_decode_test alive_thread_pool_test -j3
```
(147 steps, 2 min; log `logs/rebuild-20261209.txt`). Same PLAIN_SKIP, no NATIVE.

| test | execs | instr. s/exec | result | vs. previous |
|---|---|---|---|---|
| numas_gguf_fallback_test | 500 | 0.77 (385 s) | 500 PASS, 0 buggy, no reports | unchanged (0 reports). Now all 500 executions count as *complete* (before: 0 complete, because spinning pool workers were alive at exit; main's exit now ends the execution) |
| alive_thread_pool_test | 500 | 0.27 (136 s) | 500 PASS, 0 buggy, no reports | unchanged (before 0.19 s/exec; the machine was shared with other runs) |

Commands: `scripts/fastllm/run.sh c11 numas_gguf_fallback_test 500 1500`,
`scripts/fastllm/run.sh c11 alive_thread_pool_test 500 1500`; logs
`logs/numas500-20261209.txt`, `logs/pool500-20261209.txt`.

No new, gone, or changed reports; no tool crash, hang, or suspected false positive. The extra
stack-object store instrumentation surfaced nothing here.
