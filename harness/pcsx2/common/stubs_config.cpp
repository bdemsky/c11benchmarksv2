// Stub for the emulator configuration object (pcsx2/Pcsx2Config.cpp pulls in
// the whole settings system). Only default values are provided; harnesses set
// the few fields they need in main() before starting any thread.
#include "Config.h"

// GS.VsyncQueueSize = 2 comes from its default member initializer; the
// HWDownloadMode default is the one GSOptions() sets in Pcsx2Config.cpp.
const char* Pcsx2Config::GSOptions::DEFAULT_CAPTURE_CONTAINER = "mp4";
TraceLogFilters::TraceLogFilters() { Enabled = false; }
TraceLogsEE::TraceLogsEE() {}
TraceLogsIOP::TraceLogsIOP() {}
TraceLogsMISC::TraceLogsMISC() {}
Pcsx2Config::SpeedhackOptions::SpeedhackOptions() {}
Pcsx2Config::ProfilerOptions::ProfilerOptions() {}
Pcsx2Config::RecompilerOptions::RecompilerOptions() {}
Pcsx2Config::CpuOptions::CpuOptions() {}
Pcsx2Config::GSOptions::GSOptions()
{
	bitsets[0] = 0;
	bitsets[1] = 0;
	HWDownloadMode = GSHardwareDownloadMode::Enabled;
}
Pcsx2Config::SPU2Options::SPU2Options() {}
Pcsx2Config::DEV9Options::DEV9Options() {}
Pcsx2Config::GamefixOptions::GamefixOptions() {}
Pcsx2Config::SavestateOptions::SavestateOptions() {}
Pcsx2Config::FilenameOptions::FilenameOptions() {}
Pcsx2Config::EmulationSpeedOptions::EmulationSpeedOptions() {}
Pcsx2Config::USBOptions::USBOptions() {}
Pcsx2Config::PadOptions::PadOptions() {}
Pcsx2Config::AchievementsOptions::AchievementsOptions() {}
Pcsx2Config::Pcsx2Config() { bitset = 0; }
Pcsx2Config EmuConfig;

