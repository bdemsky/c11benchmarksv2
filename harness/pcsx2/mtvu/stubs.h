#pragma once
#include "common/Pcsx2Defs.h"

// Recorded by the stubbed VU1 CPU / VIF unpacker (on the MTVU thread) and by the
// stubbed MTGS/GIF hooks (on the EE thread). Plain data, no synchronization.
struct VuStubState
{
	int execute_calls = 0;
	u32 start_pc[4] = {};
	u32 vif_top_seen[4] = {};
	u32 micro_seen[4] = {}; // first word of VU1 micro memory at the program's start PC
	int clear_calls = 0;
	int unpack_calls = 0;
	u8 unpack_data[16] = {};
	u32 unpack_num_seen = 0;
	int gs_mtvu_packets = 0; // Gif_AddGSPacketMTVU calls (EE thread)
};
extern VuStubState vus;
