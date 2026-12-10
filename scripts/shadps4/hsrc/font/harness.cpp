// Harness for src/core/libraries/font/font.cpp (libSceFont HLE library, FreeType backend).
//
// The library is used the way a game uses it:
//   main: RegisterLib() + import binding (HLE loader); sceFontMemoryInit with game-supplied
//         allocator callbacks; sceFontCreateLibrary(mem, sceFontSelectLibraryFt(0));
//         sceFontSupportExternalFonts(lib, 4, formats).
//   T1, T2 (two game threads, e.g. UI and subtitles) open the SAME in-memory font on the shared
//         library; T3 opens a DIFFERENT in-memory font on it. Each thread then:
//         sceFontOpenFontMemory, sceFontSetScalePixel(32, 32), sceFontGetHorizontalLayout,
//         sceFontGetCharGlyphMetrics for 'A', 'g', '1'.
//   main, after join: opens each font once more single-threaded and checks that the metrics the
//         threads obtained equal the single-threaded ones.
// The fonts are TrueType files from the program's own source tree (embedded at build time).
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>

#include "core/libraries/font/font.h"
#include "core/libraries/font/font_error.h"
#include "core/libraries/font/fontft.h"
#include "core/libraries/libs.h"

#include "stubs.h"

using namespace Libraries;
using namespace Libraries::Font;

#define CHECK(cond)                                                                                \
    do {                                                                                           \
        if (!(cond)) {                                                                             \
            std::fprintf(stderr, "harness assertion failed: %s (%s:%d)\n", #cond, __FILE__,         \
                         __LINE__);                                                                \
            std::abort();                                                                          \
        }                                                                                          \
    } while (0)

namespace {

alignas(16) const unsigned char kFontA[] = {
#embed <NotoSans-Medium.ttf>
};
alignas(16) const unsigned char kFontB[] = {
#embed <NotoSans-Light.ttf>
};

// sceFontSupportExternalFonts format mask: every bit fontft_internal.cpp LibrarySupportStub tests.
constexpr u32 kFormats = 0x52;
constexpr u32 kCodes[] = {'A', 'g', '1'};
constexpr int kNumCodes = sizeof(kCodes) / sizeof(kCodes[0]);

// Game-supplied allocator callbacks (thread-safe libc heap; no harness synchronization).
void* Alloc(void*, u32 size) {
    return std::malloc(size);
}
void Free(void*, void* p) {
    std::free(p);
}
void* Realloc(void*, void* p, u32 size) {
    return std::realloc(p, size);
}
void* Calloc(void*, u32 n, u32 size) {
    return std::calloc(n, size);
}

const OrbisFontMemInterface kMemIface = {
    .alloc = &Alloc,
    .dealloc = &Free,
    .realloc_fn = &Realloc,
    .calloc_fn = &Calloc,
    .mspace_create = nullptr,
    .mspace_destroy = nullptr,
};

OrbisFontMem g_mem{};
OrbisFontLib g_lib = nullptr;

struct ThreadResult {
    OrbisFontHandle handle = nullptr;
    OrbisFontHorizontalLayout layout{};
    OrbisFontGlyphMetrics metrics[kNumCodes]{};
};
ThreadResult g_res[3];

void UseFont(const unsigned char* data, u32 size, ThreadResult& out) {
    OrbisFontHandle h = nullptr;
    CHECK(sceFontOpenFontMemory(g_lib, data, size, nullptr, &h) == ORBIS_OK);
    CHECK(h != nullptr);
    out.handle = h;
    CHECK(sceFontSetScalePixel(h, 32.0f, 32.0f) == ORBIS_OK);
    CHECK(sceFontGetHorizontalLayout(h, &out.layout) == ORBIS_OK);
    for (int i = 0; i < kNumCodes; i++) {
        CHECK(sceFontGetCharGlyphMetrics(h, kCodes[i], &out.metrics[i]) == ORBIS_OK);
    }
}

bool SameMetrics(const OrbisFontGlyphMetrics& a, const OrbisFontGlyphMetrics& b) {
    return std::memcmp(&a, &b, sizeof(a)) == 0;
}
bool SameLayout(const OrbisFontHorizontalLayout& a, const OrbisFontHorizontalLayout& b) {
    return std::memcmp(&a, &b, sizeof(a)) == 0;
}

void CheckAgainst(const ThreadResult& got, const ThreadResult& ref) {
    CHECK(SameLayout(got.layout, ref.layout));
    for (int i = 0; i < kNumCodes; i++) {
        CHECK(SameMetrics(got.metrics[i], ref.metrics[i]));
    }
}

} // namespace

int main() {
    // HLE loader: register the library and resolve its libkernel import.
    HleModuleDefinition module{"libSceFont"};
    RegisterLib(module);
    HarnessBindFontImports(module);

    CHECK(sceFontMemoryInit(&g_mem, nullptr, 0, &kMemIface, nullptr, nullptr, nullptr) ==
          ORBIS_OK);
    CHECK(sceFontCreateLibrary(&g_mem,
                               const_cast<void*>(static_cast<const void*>(
                                   FontFt::sceFontSelectLibraryFt(0))),
                               &g_lib) == ORBIS_OK);
    CHECK(g_lib != nullptr);
    CHECK(sceFontSupportExternalFonts(g_lib, 4, kFormats) == ORBIS_OK);

    std::thread t1([] { UseFont(kFontA, sizeof(kFontA), g_res[0]); });
    std::thread t2([] { UseFont(kFontA, sizeof(kFontA), g_res[1]); });
    std::thread t3([] { UseFont(kFontB, sizeof(kFontB), g_res[2]); });
    t1.join();
    t2.join();
    t3.join();

    // Each open returned its own font handle.
    CHECK(g_res[0].handle != g_res[1].handle);
    CHECK(g_res[0].handle != g_res[2].handle);
    CHECK(g_res[1].handle != g_res[2].handle);

    // Reference results, single-threaded, on fresh handles.
    ThreadResult ref_a, ref_b;
    UseFont(kFontA, sizeof(kFontA), ref_a);
    UseFont(kFontB, sizeof(kFontB), ref_b);
    CheckAgainst(g_res[0], ref_a);
    CheckAgainst(g_res[1], ref_a);
    CheckAgainst(g_res[2], ref_b);
    // A visible glyph at 32 px has a positive advance.
    CHECK(ref_a.metrics[0].Horizontal.advance > 0.0f);
    CHECK(ref_b.metrics[0].Horizontal.advance > 0.0f);
    return 0;
}
