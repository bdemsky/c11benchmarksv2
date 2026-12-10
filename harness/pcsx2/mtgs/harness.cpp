// Harness for pcsx2/MTGS.cpp: the EE/CPU thread producing work for the GS
// thread through the MTGS ring buffer, the way VMManager / GS.cpp / SaveState /
// Gif_Unit use it. The GS renderer itself is stubbed (stubs.cpp).
//
// Threads: main starts the GS thread through the component's own
// MTGS::StartThread() and spawns one "CPU" std::thread that is the single
// producer (MTGS documents its producer-side API as CPU-thread only).
#include "stubs.h"

#include "GS.h"
#include "Gif_Unit.h"
#include "MTGS.h"
#include "SaveState.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>
#include <vector>

#define CHECK(cond)                                                              \
	do                                                                           \
	{                                                                            \
		if (!(cond))                                                             \
		{                                                                        \
			std::fprintf(stderr, "CHECK failed: %s (%s:%d)\n", #cond, __FILE__, __LINE__); \
			std::abort();                                                        \
		}                                                                        \
	} while (0)

static constexpr int kAsyncCalls = 4;

// Written only by the AsyncCall functions (which run on the GS thread).
static int s_async_order[kAsyncCalls];
static int s_async_count = 0;
static bool s_async_on_gs_thread = true;

static void CpuThread()
{
	const std::thread::id cpu_id = std::this_thread::get_id();

	// VMManager.cpp:1571-1572
	const bool opened = MTGS::WaitForOpen();
	CHECK(opened);
	CHECK(MTGS::IsOpen());
	CHECK(gs.open_calls == 1);

	// GS.cpp:25 (gsReset -> hardware reset)
	MTGS::ResetGS(true);

	// Achievements.cpp / VMManager.cpp: queue functions for the GS thread.
	for (int i = 0; i < kAsyncCalls; i++)
	{
		MTGS::RunOnGSThread([i, cpu_id]() {
			if (std::this_thread::get_id() == cpu_id)
				s_async_on_gs_thread = false;
			s_async_order[s_async_count++] = i;
		});
	}

	// Gif_Unit.h FlushToMTGS -> Gif_AddCompletedGSPacket (EE thread).
	Gif_Path& p3 = gifUnit.gifPath[GIF_PATH_3];
	for (u32 i = 0; i < 32; i++)
		p3.buffer[i] = static_cast<u8>(i * 3 + 1);
	GS_Packet pack;
	pack.offset = 0;
	pack.size = 32;
	Gif_AddCompletedGSPacket(pack, GIF_PATH_3);
	Gif_AddBlankGSPacket(16, GIF_PATH_3);

	// GS.cpp:334 gsPostVsyncStart: three frames; VsyncQueueSize is 2, so the
	// third call has to wait for the GS thread to drain a vsync.
	for (int i = 0; i < 3; i++)
		MTGS::PostVsyncStart(false);

	// SaveState.cpp:765: result/pixels are used right after return.
	u32 w = 0, h = 0;
	std::vector<u32> pixels;
	const bool snap = MTGS::SaveMemorySnapshot(4, 2, true, false, &w, &h, &pixels);
	CHECK(snap);
	CHECK(w == 4 && h == 2);
	CHECK(pixels.size() == 8 && pixels[7] == 0x11223344u);

	// SaveState.cpp:352-353: retval/fdata are read right after Freeze returns.
	freezeData fd = {0, nullptr};
	MTGS::FreezeData mfd = {&fd, -1};
	MTGS::Freeze(FreezeAction::Size, mfd);
	CHECK(mfd.retval == 0);
	CHECK(fd.size == kFreezeSize);

	// SaveState.cpp:56 / VMManager.cpp:766: "Waits for the GS to empty out the
	// entire ring buffer contents."
	MTGS::WaitGS(false);
	CHECK(s_async_count == kAsyncCalls);
	for (int i = 0; i < kAsyncCalls; i++)
		CHECK(s_async_order[i] == i);
	CHECK(s_async_on_gs_thread);
	CHECK(gs.reset_calls == 1 && gs.last_reset_hw);
	CHECK(gs.vsync_calls == 3);
	CHECK(MTGS::GetCurrentVsyncQueueSize() == 0);
	CHECK(gs.xfer_calls == 1 && gs.xfer_bytes == 32);
	for (u32 i = 0; i < 32; i++)
		CHECK(gs.xfer[i] == static_cast<u8>(i * 3 + 1));
	CHECK(p3.readAmount.load() == 0); // "Amount of data MTGS still needs to read"
	CHECK(gs.snapshot_calls == 1 && gs.freeze_calls == 1);

	// GS.cpp:44 soft reset, then FiFo.cpp:41 / Vif1_Dma.cpp:63 InitAndReadFIFO:
	// the caller consumes the buffer immediately after return.
	MTGS::ResetGS(false);
	alignas(16) u8 fifo[32];
	std::memset(fifo, 0, sizeof(fifo));
	MTGS::InitAndReadFIFO(fifo, 2);
	for (u32 i = 0; i < 32; i++)
		CHECK(fifo[i] == static_cast<u8>(0xA0 + i));
	CHECK(gs.reset_calls == 2 && !gs.last_reset_hw);

	// VMManager.cpp:1768
	MTGS::WaitForClose();
	CHECK(!MTGS::IsOpen());
	CHECK(gs.close_calls == 1);
}

int main()
{
	MTGS::StartThread(); // thread 1: the GS thread
	std::thread cpu(CpuThread); // thread 2: the EE/CPU thread
	cpu.join();
	MTGS::ShutdownThread(); // joins the GS thread
	CHECK(gs.open_calls == 1 && gs.close_calls == 1);
	CHECK(gs.gs_thread != std::thread::id());
	return 0;
}
