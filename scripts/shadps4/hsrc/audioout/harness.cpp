// Harness for src/core/libraries/audio/audioout.cpp (sceAudioOut HLE library).
//
// The library is used the way a game and the emulator use it:
//   main: RegisterLib() + import binding (HLE loader), sceAudioOutInit() (game start-up).
//   T1 "SFX" game thread:   sceAudioOutOpen(SYSTEM, MAIN, S16 stereo, 256 frames),
//                           sceAudioOutOutput x3 with a sceAudioOutSetVolume in between,
//                           sceAudioOutOutput(NULL) (wait for drain), sceAudioOutGetPortState,
//                           sceAudioOutClose.
//   T2 "BGM" game thread:   sceAudioOutOpen(SYSTEM, BGM, S16 stereo, 256 frames),
//                           sceAudioOutOutput x3, sceAudioOutGetLastOutputTime,
//                           sceAudioOutOutput(NULL), sceAudioOutClose.
//   T3 emulator IPC thread: AudioOut::AdjustVol() x2 (core/ipc/ipc.cpp "ADJUST_VOLUME").
// Each sceAudioOutOpen starts the library's own output thread (AudioOutputThread) through the
// libkernel pthread_create import; sceAudioOutClose stops and joins it.
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>

#include "core/libraries/audio/audioout.h"
#include "core/libraries/audio/audioout_error.h"
#include "core/libraries/libs.h"
#include "core/libraries/system/userservice.h"

#include "stubs.h"

using namespace Libraries;
using namespace Libraries::AudioOut;

#define CHECK(cond)                                                                                \
    do {                                                                                           \
        if (!(cond)) {                                                                             \
            std::fprintf(stderr, "harness assertion failed: %s (%s:%d)\n", #cond, __FILE__,         \
                         __LINE__);                                                                \
            std::abort();                                                                          \
        }                                                                                          \
    } while (0)

namespace {

constexpr u32 kFrames = 256;
constexpr u32 kChannels = 2; // S16Stereo
constexpr int kBuffers = 3;
constexpr s16 kMainPattern = 1000;
constexpr s16 kBgmPattern = 2000;

s32 g_handle_main = 0;
s32 g_handle_bgm = 0;

OrbisAudioOutParamExtendedInformation StereoS16Param() {
    OrbisAudioOutParamExtendedInformation param;
    const u32 raw = static_cast<u32>(OrbisAudioOutParamFormat::S16Stereo); // no attributes
    std::memcpy(&param, &raw, sizeof(raw));
    return param;
}

void FillBuffer(s16 (&buf)[kFrames * kChannels], s16 value) {
    for (auto& s : buf) {
        s = value;
    }
}

void SfxThread() {
    const s32 h = sceAudioOutOpen(UserService::ORBIS_USER_SERVICE_USER_ID_SYSTEM,
                                  OrbisAudioOutPort::Main, 0, kFrames, 48000, StereoS16Param());
    CHECK(h >= 0);
    g_handle_main = h;

    s16 buf[kFrames * kChannels];
    for (int k = 0; k < kBuffers; k++) {
        FillBuffer(buf, static_cast<s16>(kMainPattern + k));
        CHECK(sceAudioOutOutput(h, buf) == static_cast<s32>(kFrames));
        if (k == 0) {
            s32 vol[8] = {ORBIS_AUDIO_OUT_VOLUME_0DB / 2, ORBIS_AUDIO_OUT_VOLUME_0DB / 2};
            CHECK(sceAudioOutSetVolume(h, 0x3, vol) == ORBIS_OK);
        }
    }
    // NULL pointer: wait until the previously submitted buffer has been consumed.
    CHECK(sceAudioOutOutput(h, nullptr) == 0);

    OrbisAudioOutPortState state{};
    CHECK(sceAudioOutGetPortState(h, &state) == ORBIS_OK);

    CHECK(sceAudioOutClose(h) == ORBIS_OK);
}

void BgmThread() {
    const s32 h = sceAudioOutOpen(UserService::ORBIS_USER_SERVICE_USER_ID_SYSTEM,
                                  OrbisAudioOutPort::Bgm, 0, kFrames, 48000, StereoS16Param());
    CHECK(h >= 0);
    g_handle_bgm = h;

    s16 buf[kFrames * kChannels];
    for (int k = 0; k < kBuffers; k++) {
        FillBuffer(buf, static_cast<s16>(kBgmPattern + k));
        CHECK(sceAudioOutOutput(h, buf) == static_cast<s32>(kFrames));
    }
    u64 t = 0;
    CHECK(sceAudioOutGetLastOutputTime(h, &t) == ORBIS_OK);
    CHECK(sceAudioOutOutput(h, nullptr) == 0);

    CHECK(sceAudioOutClose(h) == ORBIS_OK);
}

void IpcThread() {
    for (int i = 0; i < 2; i++) {
        AdjustVol();
    }
}

void CheckStream(const BackendRecord& rec, s16 pattern) {
    CHECK(rec.opened == 1);
    CHECK(rec.buffer_size == kFrames * kChannels * sizeof(s16));
    // Every submitted buffer reached the device exactly once, in submission order, unmodified.
    CHECK(rec.outputs == kBuffers);
    for (int k = 0; k < kBuffers; k++) {
        CHECK(rec.uniform[k]);
        CHECK(rec.first_sample[k] == static_cast<s16>(pattern + k));
    }
}

} // namespace

int main() {
    // HLE loader: register the library and resolve its libkernel imports.
    HleModuleDefinition module{"libSceAudioOut"};
    RegisterLib(module);
    HarnessBindAudioOutImports(module);

    CHECK(sceAudioOutInit() == ORBIS_OK);

    std::thread t1(SfxThread);
    std::thread t2(BgmThread);
    std::thread t3(IpcThread);
    t1.join();
    t2.join();
    t3.join();

    CHECK(g_handle_main != g_handle_bgm);
    CheckStream(g_backend_records[static_cast<int>(OrbisAudioOutPort::Main)], kMainPattern);
    CheckStream(g_backend_records[static_cast<int>(OrbisAudioOutPort::Bgm)], kBgmPattern);
    // The volume set by the game reached the device for both channels of the MAIN port.
    const auto& main_rec = g_backend_records[static_cast<int>(OrbisAudioOutPort::Main)];
    CHECK(main_rec.last_volume[0] == ORBIS_AUDIO_OUT_VOLUME_0DB / 2);
    CHECK(main_rec.last_volume[1] == ORBIS_AUDIO_OUT_VOLUME_0DB / 2);
    return 0;
}
