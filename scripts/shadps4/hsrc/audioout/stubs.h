#pragma once
#include <array>
#include "common/types.h"
#include "core/libraries/libs.h"

namespace Libraries::AudioOut {
constexpr u32 kMaxRecordedPortTypes = 8; // indexed by OrbisAudioOutPort (Main=0 ... PadSpk=4)
constexpr u32 kMaxRecordedOutputs = 32;

// What the stub host audio device saw for the port of one type.
struct BackendRecord {
    u32 opened = 0;
    u32 buffer_size = 0;
    u32 outputs = 0; // number of PortBackend::Output calls
    s16 first_sample[kMaxRecordedOutputs]{};
    bool uniform[kMaxRecordedOutputs]{};
    u32 set_volume_calls = 0;
    std::array<int, 8> last_volume{};
};
extern BackendRecord g_backend_records[kMaxRecordedPortTypes];
} // namespace Libraries::AudioOut

// Resolves audioout.cpp's libkernel import table (what the HLE linker does at load time).
void HarnessBindAudioOutImports(Libraries::HleModuleDefinition& module);
