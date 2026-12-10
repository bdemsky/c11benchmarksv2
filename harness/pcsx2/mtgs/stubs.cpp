// Stubs for the emulated-hardware side of MTGS (the GS renderer, emulator
// configuration, VM state). These only record what the GS thread asked for, so
// the harness can check it; they contain no synchronization of their own. All
// "gs_*" state below is written only on the GS thread and read by the CPU
// thread only after an MTGS call that promises the GS thread is done.
#include "stubs.h"

#include "Config.h"
#include "GS.h"
#include "Gif_Unit.h"
#include "Host.h"
#include "MTVU.h"
#include "VMManager.h"
#include "common/HostSys.h"

#include <cstring>

GsStubState gs;

// ---- emulated memory / units -------------------------------------------------
alignas(16) u8 g_RealGSMem[Ps2MemSize::GSregs];
alignas(__pagealignsize) u8 eeHw[Ps2MemSize::Hardware];
alignas(16) vifStruct vif0, vif1;
Gif_Unit gifUnit;
VU_Thread::VU_Thread() {}
VU_Thread::~VU_Thread() {}
VU_Thread vu1Thread;

// ---- host / VM ------------------------------------------------------------------
bool PageFaultHandler::InstallSecondaryThread() { return true; }
VMState VMManager::GetState() { return VMState::Running; }
GSVSyncMode VMManager::GetEffectiveVSyncMode() { return GSVSyncMode::Disabled; }
bool VMManager::ShouldAllowPresentThrottle() { return false; }
std::string Host::TranslateToString(const std::string_view context, const std::string_view msg) { return std::string(msg); }
void Host::AddIconOSDMessage(std::string key, const char* icon, const std::string_view message, float duration) {}

// ---- GS renderer ------------------------------------------------------------------
bool GSopen(const Pcsx2Config::GSOptions& config, GSRendererType renderer, u8* basemem, GSVSyncMode vsync_mode, bool allow_present_throttle)
{
	gs.open_calls++;
	gs.gs_thread = std::this_thread::get_id();
	return true;
}
void GSclose() { gs.close_calls++; }
void GSreset(bool hardware_reset)
{
	gs.reset_calls++;
	gs.last_reset_hw = hardware_reset;
}
void GSgifSoftReset(u32 mask) {}
void GSgifTransfer(const u8* mem, u32 size)
{
	const u32 bytes = size * 16;
	for (u32 i = 0; i < bytes && gs.xfer_bytes < sizeof(gs.xfer); i++)
		gs.xfer[gs.xfer_bytes++] = mem[i];
	gs.xfer_calls++;
}
void GSvsync(u32 field, bool registers_written) { gs.vsync_calls++; }
int GSfreeze(FreezeAction mode, freezeData* data)
{
	gs.freeze_calls++;
	if (mode == FreezeAction::Size)
		data->size = kFreezeSize;
	return 0;
}
void GSInitAndReadFIFO(u8* mem, u32 size)
{
	for (u32 i = 0; i < size * 16; i++)
		mem[i] = static_cast<u8>(0xA0 + i);
}
void GSReadLocalMemoryUnsync(u8* mem, u32 qwc, u64 BITBLITBUF, u64 TRXPOS, u64 TRXREG) {}
bool GSIsHardwareRenderer() { return false; }
bool GSHasDisplayWindow() { return false; }
void GSPresentCurrentFrame() {}
void GSThrottlePresentation() {}
void GSGameChanged() {}
void GSResetStats() {}
void GSUpdateConfig(const Pcsx2Config::GSOptions& new_config) {}
void GSResizeDisplayWindow(u32 width, u32 height, float scale) {}
void GSUpdateDisplayWindow() {}
void GSSetVSyncMode(GSVSyncMode mode, bool allow_present_throttle) {}
void GSSetSoftwareRendering(bool software_renderer, GSInterlaceMode interlace) {}
bool GSSaveSnapshotToMemory(u32 window_width, u32 window_height, bool apply_aspect, bool crop_borders,
	u32* width, u32* height, std::vector<u32>* pixels)
{
	gs.snapshot_calls++;
	*width = window_width;
	*height = window_height;
	pixels->assign(static_cast<size_t>(window_width) * window_height, 0x11223344u);
	return true;
}
