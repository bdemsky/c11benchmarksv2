// Shared minimal stubs for the shadPS4 harnesses: logging and assertion back-ends.
// No synchronization is used here. Logging is disabled for every class (Level::Off), so
// LOG_* calls in the program short-circuit; VLog is only reached from a failing program
// ASSERT/UNREACHABLE, where it prints the message before aborting.
#include <cstdio>
#include <cstdlib>
#include <fmt/format.h>
#include "common/assert.h"
#include "common/logging/log.h"

namespace Common::Log {

static std::array<Level, NUM_LOG_CLASSES> MakeLevels() {
    std::array<Level, NUM_LOG_CLASSES> levels{};
    levels.fill(Level::Off);
    return levels;
}
std::array<Level, NUM_LOG_CLASSES> g_class_levels = MakeLevels();

void VLog(Class, Level, const char* file, int line, const char* func, fmt::string_view format,
          fmt::format_args args) {
    const std::string msg = fmt::vformat(format, args);
    std::fprintf(stderr, "%s:%d %s: %s\n", file, line, func, msg.c_str());
}

} // namespace Common::Log

void assert_fail_impl() {
    std::fprintf(stderr, "shadPS4 ASSERT failed\n");
    std::abort();
}

[[noreturn]] void unreachable_impl() {
    std::fprintf(stderr, "shadPS4 UNREACHABLE reached\n");
    std::abort();
}
