// Minimal stubs for common/ helpers that are unrelated to the concurrency under
// test (logging, assertion reporting, spin calibration). No synchronization.
#include "common/Pcsx2Defs.h"
#include "common/Console.h"
#include "common/HostSys.h"
#include <cstdarg>
#include <cstdio>
#include <cstdlib>

void pxOnAssertFail(const char* file, int line, const char* func, const char* msg)
{
	std::fprintf(stderr, "pxAssert failed: %s:%d %s: %s\n", file, line, func, msg ? msg : "");
	std::abort();
}

void Log::Writev(LOGLEVEL level, ConsoleColors color, const char* format, va_list ap)
{
	(void)level; (void)color; (void)format; (void)ap;
}

// Used only by the *WithSpin variants of WorkSema (not exercised).
u32 ShortSpin() { return 500; }
const u32 SPIN_TIME_NS = 50 * 1000;
