#pragma once
#include "common/Pcsx2Defs.h"
#include <thread>

static constexpr int kFreezeSize = 1234;

// Recorded by the stubbed GS renderer on the GS thread (plain data, no sync).
struct GsStubState
{
	int open_calls = 0;
	int close_calls = 0;
	int reset_calls = 0;
	bool last_reset_hw = false;
	int vsync_calls = 0;
	int freeze_calls = 0;
	int snapshot_calls = 0;
	int xfer_calls = 0;
	u32 xfer_bytes = 0;
	u8 xfer[256] = {};
	std::thread::id gs_thread;
};
extern GsStubState gs;
