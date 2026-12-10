// Harness for pcsx2/MTVU.cpp (VU_Thread, the multi-threaded VU1 ring buffer).
// The EE thread is the only producer (MTVU.h: "This class should only be
// accessed from the EE thread"); the MTVU thread consumes; the MTGS thread
// consumes one semaXGkick post per finished VU1 program.
//
// Threads: main opens the VU thread through VU_Thread::Open() (thread 1, as
// VMManager.cpp:2720 does), then spawns an EE std::thread (thread 2) and an
// MTGS-role std::thread (thread 3) that mirrors the Command::MTVUGSPacket
// handling in MTGS.cpp (semaXGkick.Wait, GetGSPacketMTVU, PopGSPacketMTVU).
#include "stubs.h"

#include "Common.h"
#include "Gif_Unit.h"
#include "MTVU.h"
#include "VU.h"
#include "VUmicro.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>

#define CHECK(cond)                                                              \
	do                                                                           \
	{                                                                            \
		if (!(cond))                                                             \
		{                                                                        \
			std::fprintf(stderr, "CHECK failed: %s (%s:%d)\n", #cond, __FILE__, __LINE__); \
			std::abort();                                                        \
		}                                                                        \
	} while (0)

static constexpr int kPrograms = 2;
alignas(16) static u8 s_vu1_micro[VU1_PROGSIZE];
alignas(16) static u8 s_vu1_mem[VU1_MEMSIZE];

static void EEThread()
{
	// Memory.cpp:845 vuMicroWrite32 / Memory.cpp:938 vuDataWrite32 under THREAD_VU1:
	// writes are queued; Memory.cpp:794 vuMicroRead32 waits with WaitVU() and then
	// reads VU1.Micro directly.
	const u32 prog0 = 0x11223344u, prog1 = 0x55667788u, data0 = 0xCAFEF00Du;
	vu1Thread.WriteMicroMem(0x100, &prog0, sizeof(prog0));
	vu1Thread.WriteMicroMem(0x200, &prog1, sizeof(prog1));
	vu1Thread.WriteDataMem(0x40, &data0, sizeof(data0));

	// Vif.cpp:377/394: row/col register writes.
	const u32 row[4] = {0x01020304u, 0x05060708u, 0x090A0B0Cu, 0x0D0E0F10u};
	const u32 col[4] = {0xA1A2A3A4u, 0xB1B2B3B4u, 0xC1C2C3C4u, 0xD1D2D3D4u};
	std::memcpy(&vif1.MaskRow, row, sizeof(row));
	std::memcpy(&vif1.MaskCol, col, sizeof(col));
	vu1Thread.WriteRow(vif1);
	vu1Thread.WriteCol(vif1);

	// Vif_Unpack.cpp:375: an unpack executed on the VU thread.
	alignas(16) u8 unpack[16];
	for (int i = 0; i < 16; i++)
		unpack[i] = static_cast<u8>(0x80 + i);
	VIFregisters regs;
	std::memset(&regs, 0, sizeof(regs));
	regs.num = 1;
	regs.cycle.wl = 4;
	regs.cycle.cl = 4;
	vu1Thread.VifUnpack(vif1, regs, unpack, sizeof(unpack));

	// VU1micro.cpp:62: start two VU1 programs (addr is in 8-byte units).
	vu1Thread.ExecuteVU(0x100 >> 3, 7, 0, 0);
	vu1Thread.ExecuteVU(0x200 >> 3, 9, 0, 0);

	// VU1micro.cpp:29 / SaveState.cpp:55: wait for the VU thread to finish.
	vu1Thread.WaitVU();
	CHECK(vu1Thread.IsDone()); // "Used for assertions..."

	u32 v;
	std::memcpy(&v, &VU1.Micro[0x100], 4);
	CHECK(v == prog0);
	std::memcpy(&v, &VU1.Micro[0x200], 4);
	CHECK(v == prog1);
	std::memcpy(&v, &VU1.Mem[0x40], 4);
	CHECK(v == data0);
	CHECK(std::memcmp(&vu1Thread.vif.MaskRow, &vif1.MaskRow, sizeof(u128)) == 0);
	CHECK(std::memcmp(&vu1Thread.vif.MaskCol, &vif1.MaskCol, sizeof(u128)) == 0);

	CHECK(vus.unpack_calls == 1);
	CHECK(std::memcmp(vus.unpack_data, unpack, sizeof(unpack)) == 0);
	CHECK(vus.unpack_num_seen == 1);

	CHECK(vus.execute_calls == kPrograms);
	CHECK(vus.start_pc[0] == 0x100 && vus.start_pc[1] == 0x200);
	CHECK(vus.vif_top_seen[0] == 7 && vus.vif_top_seen[1] == 9);
	// Queued writes are processed before a later queued program executes.
	CHECK(vus.micro_seen[0] == prog0 && vus.micro_seen[1] == prog1);
	CHECK(vus.clear_calls == 2); // CpuVU1->Clear for each micro write
}

static void MTGSRole()
{
	// MTGS.cpp Command::MTVUGSPacket: wait until the VU1 program finished, then
	// take its path-1 packet.
	Gif_Path& path = gifUnit.gifPath[GIF_PATH_1];
	for (int i = 0; i < kPrograms; i++)
	{
		vu1Thread.semaXGkick.Wait();
		// "Tell MTGS a path1 packet is complete": a packet must be queued.
		CHECK(path.GetPendingGSPackets() >= 1);
		GS_Packet gsPack = path.GetGSPacketMTVU();
		path.readAmount.fetch_sub(gsPack.size + gsPack.readAmount, std::memory_order_acq_rel);
		path.PopGSPacketMTVU();
	}
}

int main()
{
	EmuConfig.Cpu.Recompiler.EnableVU1 = true; // THREAD_VU1 = REC_VU1 && vuThread
	EmuConfig.Speedhacks.vuThread = true;
	EmuConfig.Speedhacks.vu1Instant = true; // Pcsx2Config.cpp default
	EmuConfig.Speedhacks.EECycleSkip = 0;   // Pcsx2Config.cpp default
	VU1.Micro = s_vu1_micro;
	VU1.Mem = s_vu1_mem;

	vu1Thread.Open();                 // thread 1: MTVU thread
	std::thread ee(EEThread);         // thread 2: EE thread (producer)
	std::thread mtgs(MTGSRole);       // thread 3: MTGS side of semaXGkick
	ee.join();
	mtgs.join();
	CHECK(gifUnit.gifPath[GIF_PATH_1].GetPendingGSPackets() == 0);
	CHECK(vus.gs_mtvu_packets == kPrograms);
	vu1Thread.Close();
	return 0;
}
