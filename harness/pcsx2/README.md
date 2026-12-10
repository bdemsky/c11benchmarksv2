# PCSX2 concurrency harnesses

Program: PCSX2 at commit 90d95dd5a695e716177ea94d38af577c6f676f75
(source `/home/bdemsky/mc/benchmarks/src/pcsx2`).

Harnesses were written for the first three components on the list. Each one
could be driven from host code, so none were skipped:

| component | directory | threads (besides main) |
|---|---|---|
| `pcsx2/MTGS.cpp` | `mtgs/` | GS thread (started by `MTGS::StartThread`) + CPU/EE `std::thread` |
| `pcsx2/CDVD/ThreadedFileReader.cpp` | `threadedfilereader/` | read thread (started by the `ThreadedFileReader` constructor) + client `std::thread` |
| `pcsx2/MTVU.cpp` | `mtvu/` | MTVU thread (started by `VU_Thread::Open`) + EE `std::thread` + MTGS-role `std::thread` |

The other components (`common/Semaphore.cpp`, `pcsx2/GS/GSCapture.cpp`,
`pcsx2/VMManager.cpp`) were not looked at, because the quota of three was already
met. `common/Semaphore.cpp` (WorkSema, KernelSemaphore) is still compiled into the
MTGS and MTVU harnesses, since those components use it to synchronize.

## Building and running

Every harness compiles the component's `.cpp` file and the program's own
`common/` threading sources (`Semaphore.cpp`, `Linux/LnxThreads.cpp`, and others
as needed) from the source tree. The compiler is `$CXX` (default `clang++-21`)
and extra flags come from `$CXXFLAGS`. Shared include paths and defines are in
`common/flags.sh`. The build uses the generated headers in `build-native/`
(`build-native/common/include`, `build-native/pcsx2`). It links no libraries
from the build tree, so an instrumented copy can be built by changing `CXX` and
`CXXFLAGS` alone. The output goes to `<component>/build/harness` (`$OUT`
overrides the directory).

```
bin/dk harness/pcsx2/mtgs/build.sh
bin/dk harness/pcsx2/mtgs/build/harness       # exit 0 == all assertions hold
bin/dk harness/pcsx2/common/run_many.sh harness/pcsx2/mtgs/build/harness 1000
```

The stubs shared by the harnesses are in `common/`. None of them synchronize.
- `stubs_common.cpp` covers `pxOnAssertFail` (it prints and aborts), `Log::Writev`
  (it discards the message), and `ShortSpin`/`SPIN_TIME_NS`. The last two are
  used only by the `*WithSpin` WorkSema variants, which no harness exercises.
- `stubs_config.cpp` stands in for the `Pcsx2Config` constructors, because the
  real `Pcsx2Config.cpp` pulls in the whole settings system. The fields MTGS
  reads keep their default values. The MTVU harness sets its few fields in
  `main` before it starts any thread.

Each assertion is a `CHECK(...)` in the harness. A failed check prints a message
and aborts.

---

## 1. MTGS (`mtgs/`)

**What it does.** `main` calls `MTGS::StartThread()`, which creates the GS
thread, and then spawns one CPU thread. MTGS is single-producer: per the header,
its producer API "should only be called from the CPU thread", and in the program
the EE/CPU thread is the only caller. The CPU thread does the following, in order:

1. `WaitForOpen()`
2. `ResetGS(true)`
3. `RunOnGSThread(f_i)` for i = 0..3
4. `Gif_AddCompletedGSPacket` (32 bytes on path 3) and `Gif_AddBlankGSPacket`
5. `PostVsyncStart(false)` three times. `VsyncQueueSize` is 2, so the third call
   blocks on `s_sem_Vsync` until the GS thread drains a vsync.
6. `SaveMemorySnapshot`
7. `Freeze(Size)`
8. `WaitGS(false)`
9. `ResetGS(false)`
10. `InitAndReadFIFO`
11. `WaitForClose()`

After the CPU thread finishes, `main` joins it and calls `ShutdownThread()`. The
renderer behind `GSopen`, `GSvsync`, `GSfreeze` and the other GS calls is a stub
(`mtgs/stubs.cpp`). It only records what it was asked to do, and only on the GS
thread.

**Program usage mirrored.**
- `WaitForOpen`: VMManager.cpp:1571-1572
- `ResetGS(true)`: GS.cpp:25
- `ResetGS(false)`: GS.cpp:44
- `RunOnGSThread`: Achievements.cpp:1163 and others, VMManager.cpp:916
- `Gif_AddCompletedGSPacket`: Gif_Unit.h:585 (`AddCompletedGSPacket`, EE thread)
- `Gif_AddBlankGSPacket`: Gif_Unit.h:302
- `PostVsyncStart`: GS.cpp:334
- `SaveMemorySnapshot`: SaveState.cpp:765
- `Freeze`: SaveState.cpp:352-353
- `WaitGS(false)`: SaveState.cpp:56, VMManager.cpp:766
- `InitAndReadFIFO`: FiFo.cpp:41, Vif1_Dma.cpp:63
- `WaitForClose`: VMManager.cpp:1768
- `ShutdownThread`: VMManager.cpp:456

**Assertions.**

| assertion | contract source |
|---|---|
| `WaitForOpen()` returns true, `IsOpen()` is true, and GSopen ran exactly once | `bool WaitForOpen()` returns the open result (MTGS.cpp `WaitForOpen`: "did we succeed?"). VMManager.cpp:1572 treats `true` as "GS is open". |
| `SaveMemorySnapshot` returns the renderer's result, and width, height and pixels are filled | SaveState.cpp:765 uses the return value and the out-params as soon as the call returns. |
| `Freeze`: `retval` is 0 and `fdata->size` is set | MTGS.h `FreezeData::retval`: "value returned from the call, valid only after an mtgsWaitGS()". `Freeze` itself calls `WaitGS`, and SaveState.cpp:353 reads the results right after the call. |
| after `WaitGS(false)`: all 4 async calls ran, in queue order, on a thread other than the CPU thread | MTGS.h: "Waits for the GS to empty out the entire ring buffer contents." The function is named `RunOnGSThread`. Callers queue dependent calls back to back and expect them to run in that order (VMManager.cpp:1761-1764). |
| after `WaitGS`: GSreset ran once with `hardware_reset=true`, and GSvsync ran 3 times | Same `WaitGS` contract. The reset and the vsync packets were queued before the wait. |
| after `WaitGS`: `GetCurrentVsyncQueueSize() == 0` | The name says it is the current vsync queue size, and once the ring buffer is empty no vsync is left queued. |
| after `WaitGS`: the GS packet bytes reached `GSgifTransfer` unchanged, and `gifPath[2].readAmount == 0` | Gif_Unit.h: `readAmount` is the "Amount of data MTGS still needs to read". The `WaitGS` contract applies as well. |
| `InitAndReadFIFO` fills the caller's buffer before it returns | FiFo.cpp:41 and Vif1_Dma.cpp:63 consume the buffer right after the call. In MTGS.cpp the function sends the request and then calls `WaitGS`. |
| after `WaitForClose()`: `IsOpen()` is false and GSclose ran once | The function name, and VMManager.cpp:1768. |

## 2. ThreadedFileReader (`threadedfilereader/`)

**What it does.** The harness uses the program's own subclass, `FlatFileReader`
(`pcsx2/CDVD/FlatFileReader.cpp`). It is the reader `InputIsoFile` picks for
plain images (InputIsoFile.cpp:40-57). The harness first writes a deterministic
640 KiB image, which is five 128 KiB FlatFileReader chunks, with `mkstemp` in
`/tmp`. `main` constructs the reader, and the constructor starts the read thread.
`main` then spawns one client thread, which does the following:

1. `Open`
2. `SetDataOffset(0)` and `SetBlockSize(2048)`
3. `ReadSync(sector 16)`
4. Seven `BeginRead`/`FinishRead` pairs on sectors 17, 18, 19, 200, 201, 3 and
   319. These cover sequential reads, a forward seek across chunks, a backward
   seek and the last sector.
5. `ReadSync(sector 64)`
6. `Close`

After the client thread finishes, `main` joins it and destroys the reader, which
joins the read thread.

The stubs in `threadedfilereader/stubs.cpp` are thin stdio wrappers for
`FileSystem::OpenCFile`, `FSeek64` and `FSize64`, plus no-op `Error`/translation
helpers. `ReadFileWithProgress` and `GetAvailablePhysicalMemory` are also
stubbed; only precaching uses them, and the harness does not exercise it.

**Program usage mirrored.**
- `Open`: InputIsoFile.cpp:197
- `SetDataOffset`/`SetBlockSize` and the first `ReadSync`: InputIsoFile.cpp:253-256
- `ReadSync`: InputIsoFile.cpp:67
- `BeginRead`: InputIsoFile.cpp:88
- `FinishRead`: InputIsoFile.cpp:103, which treats `ret <= 0` as an error and
  then reads `m_readbuffer`
- `Close`: InputIsoFile.cpp:233

**Assertions.**

| assertion | contract source |
|---|---|
| `Open` returns true and `GetBlockCount() == 320` | The function names. `GetBlockCount` in FlatFileReader.cpp is file size / block size. |
| `ReadSync` returns > 0 and the buffer holds the requested sector's bytes | The name says the read is synchronous: data is in the buffer on return. InputIsoFile treats a return `< 0` as failure. |
| after `FinishRead`: the return is > 0 and the buffer passed to `BeginRead` holds the requested sector | InputIsoFile.cpp:103-110 checks `ret <= 0` for errors and otherwise copies from the buffer it gave to `BeginRead`. |

No assertion was made about the exact byte count returned (`m_amtRead`), because
callers only test its sign.

## 3. MTVU (`mtvu/`)

**What it does.** `main` sets `THREAD_VU1` (`Cpu.Recompiler.EnableVU1` and
`Speedhacks.vuThread`) and keeps the `vu1Instant` and `EECycleSkip` defaults from
Pcsx2Config.cpp. It points `VU1.Micro` and `VU1.Mem` at static buffers. It then
calls `vu1Thread.Open()`, which starts the MTVU thread, and spawns two threads:

- **EE thread** (the only producer). It calls `WriteMicroMem` twice,
  `WriteDataMem`, `WriteRow`, `WriteCol`, `VifUnpack` (16 bytes), and
  `ExecuteVU` twice. It then calls `WaitVU()` and checks the results.
- **MTGS-role thread.** For each VU1 program it does exactly what MTGS.cpp:460-474
  (`Command::MTVUGSPacket`) does: `semaXGkick.Wait()`, `GetGSPacketMTVU()`,
  `readAmount.fetch_sub`, `PopGSPacketMTVU()`.

`main` joins both threads and calls `vu1Thread.Close()`.

`ExecuteVU` runs the real inline GIF-unit code in `Gif_Unit.h`
(`TransferGSPacketData(GIF_TRANS_MTVU)`, `Execute`, `FinishGSPacketMTVU`). The
stubs in `mtvu/stubs.cpp` stand in for the VU1 CPU (`CpuVU1`, which records the
start PC, the VIF top value and the first micro word it sees), the VIF unpacker
`dVifUnpack<1>` (which records the data), interrupt hooks, and the MTGS-side
hooks `Gif_AddGSPacketMTVU` and friends.

**Program usage mirrored.**
- `Open`: VMManager.cpp:2720
- `WriteMicroMem` / `WriteDataMem` under THREAD_VU1: Memory.cpp:845 and 938
- Reads after `WaitVU`: Memory.cpp:794 and 899
- `WriteRow` / `WriteCol`: Vif.cpp:377 and 394
- `VifUnpack`: Vif_Unpack.cpp:375
- `ExecuteVU`: VU1micro.cpp:62
- `WaitVU`: VU1micro.cpp:29, SaveState.cpp:55
- Consumer of `semaXGkick`: MTGS.cpp:460-474

**Assertions.**

| assertion | contract source |
|---|---|
| `IsDone()` after `WaitVU()` | MTVU.h: "Waits till MTVU is done processing" (`WaitVU`) and "Used for assertions..." (`IsDone`). |
| after `WaitVU`: VU1.Micro and VU1.Mem hold the written words | Memory.cpp:794 and 899 read `VU1.Micro`/`VU1.Mem` directly right after `WaitVU()` to observe the queued writes. |
| after `WaitVU`: `vu1Thread.vif.MaskRow` and `MaskCol` equal the values sent | Same `WaitVU` contract, together with the names `WriteRow` and `WriteCol`. |
| the unpacker ran once, saw the sent bytes, and saw `vifRegs.num` as sent | `VifUnpack` ("Calls the vif unpack functions from the MTVU thread"), and `WaitVU`. |
| both programs executed with start PC `addr<<3`, the given VIF `top`, and the micro code written earlier in the queue already visible | MTVU.h notes that the queue is a ring buffer processed in order. Memory.cpp and VU1micro.cpp enqueue the micro writes before `ExecuteVU` and rely on that order. |
| `CpuVU1->Clear` was called once per micro write | The `MTVU_VU_WRITE_MICRO` handler clears recompiled code for the written range, which is the reason it exists. This is a weak assertion. |
| MTGS role: after each `semaXGkick.Wait()`, `GetPendingGSPackets() >= 1` | MTVU.cpp: `semaXGkick.Post(); // Tell MTGS a path1 packet is complete`. Gif_Unit.h `GetGSPacketMTVU` expects the queue to be non-empty ("Expected gsPackQueue to have elements!"). |
| at the end: no pending path-1 packets, and `Gif_AddGSPacketMTVU` was called once per program | Each program's packet is popped by the MTGS role, and the EE side announces one packet per `ExecuteVU`. |

---

## Native results

All three harnesses were built with clang++-21 (`-std=gnu++20 -O1 -g`) in the
`bin/dk` container and run there.

| harness | sequential runs | failures | extra parallel runs (8 at a time) | failures |
|---|---|---|---|---|
| mtgs | 1000, repeated after a refactor (2000 total) | 0 | 2000 | 0 |
| threadedfilereader | 1000 | 0 | 2000 | 0 |
| mtvu | 1000 | 0 | 2000 | 0 |

No harness failed natively. Each build script was also checked with
`CXXFLAGS=-O0` and a separate `OUT` directory, and every harness built that way
passed when run.
