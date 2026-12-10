#pragma once
namespace Libraries::Kernel {
struct Pthread;
struct HostThreadContext;
// Registers a thread record so that GetHostThreadContext() can find it from other threads.
// Called only from main before any harness thread starts.
void HarnessRegisterThread(Pthread* thread, HostThreadContext* ctx);
} // namespace Libraries::Kernel
