// Minimal stubs for the font.cpp harness.
//
// font.cpp, font_internal.cpp, fontft.cpp and fontft_internal.cpp are compiled unchanged from the
// program's tree and linked with the program's vendored FreeType and zlib. The stubs replace:
//   * guest file system (MntPoints) and configuration (EmulatorSettingsImpl): only used to load
//     system fonts from the firmware font directory, which the harness does not use;
//   * the emulator's built-in (imgui) fallback font blobs: empty;
//   * on-screen notifications (imgui): ignored;
//   * Core::SleepGuestHost (wall-clock back-off used inside the library's spin loops): yields;
//   * the libkernel import sceKernelGetCompiledSdkVersion: returns a fixed SDK version, like
//     tests/stubs/kernel_stub.cpp.
// No stub uses locks or atomics.
#include <cstdio>
#include <cstdlib>
#include <thread>

#include "core/emulator_settings.h"
#include "core/file_sys/fs.h"
#include "core/libraries/kernel/time.h"
#include "core/libraries/libs.h"
#include "imgui/notifications_layer.h"

#include "stubs.h"

[[noreturn]] static void StubAbort(const char* what) {
    std::fprintf(stderr, "harness stub reached unexpectedly: %s\n", what);
    std::abort();
}

namespace Core {
void SleepGuestHost(u32) {
    std::this_thread::yield();
}
} // namespace Core

namespace Core::FileSys {
std::filesystem::path MntPoints::GetHostPath(std::string_view, bool*, HostPathType) {
    StubAbort("MntPoints::GetHostPath");
}
std::unique_ptr<IFile> MntPoints::Open(std::string_view, bool) {
    StubAbort("MntPoints::Open");
}
std::optional<std::vector<u8>> MntPoints::ReadFile(std::string_view) {
    StubAbort("MntPoints::ReadFile");
}
} // namespace Core::FileSys

std::shared_ptr<EmulatorSettingsImpl> EmulatorSettingsImpl::GetInstance() {
    StubAbort("EmulatorSettingsImpl::GetInstance (system fonts are not used)");
}
std::filesystem::path EmulatorSettingsImpl::GetFontsDir() {
    StubAbort("EmulatorSettingsImpl::GetFontsDir");
}

namespace shadNotifications {
void QueueNotification(std::string, float, position, stockIcons) {}
} // namespace shadNotifications

// Built-in fallback font blobs (generated from src/imgui/renderer/fonts in the program build).
#define EMPTY_FONT_BLOB(name)                                                                      \
    extern const unsigned int name##_compressed_size;                                              \
    extern const unsigned char name##_compressed_data[];                                           \
    const unsigned int name##_compressed_size = 0;                                                 \
    const unsigned char name##_compressed_data[1] = {0};
EMPTY_FONT_BLOB(imgui_font_notosans_light)
EMPTY_FONT_BLOB(imgui_font_notosans_regular)
EMPTY_FONT_BLOB(imgui_font_notosans_medium)
EMPTY_FONT_BLOB(imgui_font_notosans_bold)
EMPTY_FONT_BLOB(imgui_font_notosansarabic_regular)
EMPTY_FONT_BLOB(imgui_font_notosansthai_regular)
EMPTY_FONT_BLOB(imgui_font_notosanssymbols2_regular)
EMPTY_FONT_BLOB(imgui_font_notosanscjk_regular)

// ---- libkernel import used by sceFontCreateLibraryWithEdition --------------------------------
static s32 PS4_SYSV_ABI StubGetCompiledSdkVersion(s32* ver) {
    if (ver) {
        *ver = 0x4500000; // same default as tests/stubs/kernel_stub.cpp
    }
    return 0;
}

void HarnessBindFontImports(Libraries::HleModuleDefinition& module) {
    for (auto& table : module.imports) {
        for (auto& entry : table.entries) {
            if (entry.nid == "WB66evu8bsU") {
                *entry.target = reinterpret_cast<VAddr>(&StubGetCompiledSdkVersion);
            } else {
                StubAbort("unexpected import nid");
            }
        }
    }
    module.imports_bound = true;
}
