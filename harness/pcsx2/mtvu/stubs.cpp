// Stubs for MTVU's emulated-hardware dependencies: the VU1 CPU (CpuVU1), the
// VIF unpacker, EE/GS interrupt hooks and the MTGS/GIF hooks that live in
// MTGS.cpp / Gif_Unit.cpp. They only record calls; no synchronization.
#include "stubs.h"

#include "Common.h"
#include "GS.h"
#include "Gif_Unit.h"
#include "MTVU.h"
#include "R5900.h"
#include "SaveState.h"
#include "VU.h"
#include "VUmicro.h"
#include "Vif_Dynarec.h"

#include <cstring>

VuStubState vus;

alignas(16) u8 g_RealGSMem[Ps2MemSize::GSregs];
alignas(__pagealignsize) u8 eeHw[Ps2MemSize::Hardware];
alignas(16) vifStruct vif0, vif1;
alignas(16) cpuRegistersPack _cpuRegistersPack;
alignas(16) VURegs vuRegs[2];
Gif_Unit gifUnit;

class StubVU1 final : public BaseVUmicroCPU
{
public:
	const char* GetShortName() const override { return "stub"; }
	const char* GetLongName() const override { return "stub VU1"; }
	void Shutdown() override {}
	void Reset() override {}
	void SetStartPC(u32 startPC) override
	{
		if (vus.execute_calls < 4)
			vus.start_pc[vus.execute_calls] = startPC;
	}
	void Execute(u32 cycles) override
	{
		const int i = vus.execute_calls;
		if (i < 4)
		{
			vus.vif_top_seen[i] = vu1Thread.vifRegs.top;
			std::memcpy(&vus.micro_seen[i], &VU1.Micro[vus.start_pc[i] & (VU1_PROGSIZE - 1)], sizeof(u32));
		}
		VU1.cycle += 100;
		vus.execute_calls++;
	}
	void Step() override {}
	void Clear(u32 Addr, u32 Size) override { vus.clear_calls++; }
};
static StubVU1 s_vu1;
BaseVUmicroCPU* CpuVU1 = &s_vu1;

template <>
void dVifUnpack<1>(const u8* data, bool isFill)
{
	vus.unpack_calls++;
	std::memcpy(vus.unpack_data, data, sizeof(vus.unpack_data));
	vus.unpack_num_seen = vu1Thread.vifRegs.num;
}

void CPU_INT(EE_EventType n, s32 ecycle) {}
void gsIrq() {}
void hwIntcIrq(int n) {}
void gifCheckPathStatus(bool calledFromGIF) {}
void Gif_FinishIRQ() {}
bool Gif_HandlerAD(u8* pMem) { return false; }
void Gif_HandlerAD_MTVU(u8* pMem) {} // XGKICK path only, not reached
void Gif_MTGS_Wait(bool isMTVU) {}
void Gif_AddGSPacketMTVU(GS_Packet& gsPack, GIF_PATH path) { vus.gs_mtvu_packets++; }
void Gif_AddCompletedGSPacket(GS_Packet& gsPack, GIF_PATH path) {}
void Gif_AddBlankGSPacket(u32 size, GIF_PATH path) {}
bool SaveStateBase::FreezeTag(const char* src) { return false; }
