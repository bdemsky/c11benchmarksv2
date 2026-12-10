// Minimal stubs for the audioout.cpp harness.
//
// audioout.cpp and audioout_mastering.cpp are compiled unchanged from the program's tree. The
// stubs replace:
//   * the host audio device (SDLAudioOut / OpenALAudioOut backends, sdl_audio_out.cpp and
//     openal_audio_out.cpp): a PortBackend that records what it is given;
//   * configuration (EmulatorSettingsImpl / UserSettingsImpl);
//   * guest system-stack allocation, guest process time, thread naming;
//   * Common::AccurateTimer (wall-clock pacing of the output thread): Start/End do not sleep,
//     End yields;
//   * the libkernel thread services that audioout.cpp imports through its LibkernelImports
//     table (posix_pthread_attr_init/setstack/destroy, posix_pthread_create/join). They map a
//     guest thread onto one host std::thread, as the emulator's libkernel ultimately does.
// No stub uses locks or atomics.
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <thread>

#include "common/thread.h"
#include "core/emulator_settings.h"
#include "core/libraries/audio/audioout.h"
#include "core/libraries/audio/audioout_backend.h"
#include "core/libraries/kernel/threads.h"
#include "core/libraries/kernel/time.h"
#include "core/user_settings.h"

#include "stubs.h"

[[noreturn]] static void StubAbort(const char* what) {
    std::fprintf(stderr, "harness stub reached unexpectedly: %s\n", what);
    std::abort();
}

// ---- recording audio backend ---------------------------------------------------------------
namespace Libraries::AudioOut {

BackendRecord g_backend_records[kMaxRecordedPortTypes];

namespace {
class RecordingPortBackend final : public PortBackend {
public:
    RecordingPortBackend(BackendRecord& rec, u32 buffer_size) : rec{rec}, buffer_size{buffer_size} {
        rec.opened++;
        rec.buffer_size = buffer_size;
    }

    void Output(void* ptr) override {
        // Record the buffer contents: the first sample, and whether all samples are equal to it.
        const s16* samples = static_cast<const s16*>(ptr);
        const u32 count = buffer_size / sizeof(s16);
        bool uniform = true;
        for (u32 i = 1; i < count; i++) {
            if (samples[i] != samples[0]) {
                uniform = false;
            }
        }
        if (rec.outputs < kMaxRecordedOutputs) {
            rec.first_sample[rec.outputs] = samples[0];
            rec.uniform[rec.outputs] = uniform;
        }
        rec.outputs++;
    }

    void SetVolume(const std::array<int, 8>& ch_volumes) override {
        rec.last_volume = ch_volumes;
        rec.set_volume_calls++;
    }

    u32 GetOutputChannels() const override {
        return 2;
    }

    bool SharesMainDevice() const override {
        return false;
    }

private:
    BackendRecord& rec;
    u32 buffer_size;
};
} // namespace

std::unique_ptr<PortBackend> SDLAudioOut::Open(PortOut& port) {
    const u32 type = static_cast<u32>(port.type);
    if (type >= kMaxRecordedPortTypes) {
        StubAbort("SDLAudioOut::Open: unexpected port type");
    }
    return std::make_unique<RecordingPortBackend>(g_backend_records[type], port.BufferSize());
}

std::unique_ptr<PortBackend> OpenALAudioOut::Open(PortOut&) {
    StubAbort("OpenALAudioOut::Open");
}

} // namespace Libraries::AudioOut

// ---- libkernel thread services imported by audioout.cpp ------------------------------------
namespace HarnessKernel {
using namespace Libraries::Kernel;

// One guest thread per harness thread: the thread that creates the output thread (in
// sceAudioOutOpen) is the one that joins it (in sceAudioOutClose).
static thread_local std::thread t_guest_thread;
static thread_local bool t_guest_thread_used;

int PS4_SYSV_ABI pthread_attr_init(PthreadAttrT* attr) {
    *attr = nullptr;
    return 0;
}
int PS4_SYSV_ABI pthread_attr_destroy(PthreadAttrT* attr) {
    *attr = nullptr;
    return 0;
}
int PS4_SYSV_ABI pthread_attr_setstack(PthreadAttrT*, void*, size_t) {
    return 0;
}
int PS4_SYSV_ABI pthread_create(PthreadT* thread, const PthreadAttrT*, PthreadEntryFunc start,
                                void* arg) {
    if (t_guest_thread_used) {
        StubAbort("pthread_create: more than one output thread per harness thread");
    }
    t_guest_thread_used = true;
    t_guest_thread = std::thread([start, arg] { start(arg); });
    *thread = reinterpret_cast<PthreadT>(&t_guest_thread);
    return 0;
}
int PS4_SYSV_ABI pthread_join(PthreadT thread, void** ret) {
    if (reinterpret_cast<std::thread*>(thread) != &t_guest_thread) {
        StubAbort("pthread_join: thread not created by this harness thread");
    }
    t_guest_thread.join();
    t_guest_thread_used = false;
    if (ret) {
        *ret = nullptr;
    }
    return 0;
}
} // namespace HarnessKernel

void HarnessBindAudioOutImports(Libraries::HleModuleDefinition& module) {
    for (auto& table : module.imports) {
        for (auto& entry : table.entries) {
            VAddr fn = 0;
            if (entry.nid == "zHchY8ft5pk") {
                fn = reinterpret_cast<VAddr>(&HarnessKernel::pthread_attr_destroy);
            } else if (entry.nid == "wtkt-teR1so") {
                fn = reinterpret_cast<VAddr>(&HarnessKernel::pthread_attr_init);
            } else if (entry.nid == "-SrbXpGR1f0") {
                fn = reinterpret_cast<VAddr>(&HarnessKernel::pthread_attr_setstack);
            } else if (entry.nid == "OxhIB8LB-PQ") {
                fn = reinterpret_cast<VAddr>(&HarnessKernel::pthread_create);
            } else if (entry.nid == "h9CcP3J0oVM") {
                fn = reinterpret_cast<VAddr>(&HarnessKernel::pthread_join);
            } else {
                StubAbort("unexpected import nid");
            }
            *entry.target = fn;
        }
    }
    module.imports_bound = true;
}

namespace Libraries::Kernel {
void* AllocateSystemStack(size_t size) {
    return std::malloc(size);
}
void FreeSystemStack(void* addr, size_t) {
    std::free(addr);
}
} // namespace Libraries::Kernel

namespace Core {
u64 GetGuestProcessTime() {
    return 1000; // fixed, deterministic
}
} // namespace Core

// ---- timing and naming -----------------------------------------------------------------------
namespace Common {
AccurateTimer::AccurateTimer(std::chrono::nanoseconds target_interval_)
    : target_interval(target_interval_) {}
void AccurateTimer::Start() {}
void AccurateTimer::End() {
    std::this_thread::yield();
}
void SetCurrentThreadName(const char*) {}
} // namespace Common

// ---- configuration -------------------------------------------------------------------------
// Created by main before any harness thread starts (sceAudioOutInit reads it once).
static std::shared_ptr<EmulatorSettingsImpl> s_settings;
EmulatorSettingsImpl::EmulatorSettingsImpl() = default;
EmulatorSettingsImpl::~EmulatorSettingsImpl() {}
std::shared_ptr<EmulatorSettingsImpl> EmulatorSettingsImpl::GetInstance() {
    if (!s_settings) {
        s_settings = std::make_shared<EmulatorSettingsImpl>(); // default: AudioBackend::SDL
    }
    return s_settings;
}

std::shared_ptr<UserSettingsImpl> UserSettingsImpl::GetInstance() {
    StubAbort("UserSettingsImpl::GetInstance (per-user ports are not used)");
}
User* UserManager::GetUserByID(s32) {
    StubAbort("UserManager::GetUserByID");
}
