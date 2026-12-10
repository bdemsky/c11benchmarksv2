// Minimal stubs for the pthread.cpp harness.
//
// pthread.cpp and exception.cpp are compiled from the program's source tree unchanged. The
// symbols below come from parts of the emulator that the exercised paths do not need (guest
// memory manager, native host thread creation, TLS setup, debugger state, thread-record
// allocator). The paths that would need them abort if reached. No stub synchronizes.
//
// thread_state.cpp is replaced: its ThreadState constructor reserves guest address space through
// the emulated memory manager. Only GetHostThreadContext() is needed by the exercised paths; the
// stub resolves a Pthread to its HostThreadContext through a fixed table that the harness fills
// before it starts any thread and never changes afterwards (the program's version looks the
// thread up in ThreadState::host_contexts, filled by ThreadState::Alloc when the thread record is
// created, also before the thread can be named by other threads).
#include <cerrno>
#include <cstdio>
#include <cstdlib>

#include "core/debug_state.h"
#include "core/libraries/kernel/orbis_error.h"
#include "core/libraries/kernel/kernel.h"
#include "core/libraries/kernel/threads/pthread.h"
#include "core/libraries/kernel/threads/thread_state.h"
#include "core/thread.h"
#include "core/tls.h"

#include "harness_threads.h"

[[noreturn]] static void StubAbort(const char* what) {
    std::fprintf(stderr, "harness stub reached unexpectedly: %s\n", what);
    std::abort();
}

// ---- thread_state.cpp replacement -------------------------------------------------------------
namespace Libraries::Kernel {

thread_local Pthread* g_curthread{};
thread_local HostThreadContext* g_curhostthread{};

static constexpr int MaxHarnessThreads = 8;
static Pthread* s_threads[MaxHarnessThreads];
static HostThreadContext* s_contexts[MaxHarnessThreads];
static int s_num_threads;

void HarnessRegisterThread(Pthread* thread, HostThreadContext* ctx) {
    if (s_num_threads >= MaxHarnessThreads) {
        StubAbort("too many harness threads");
    }
    s_threads[s_num_threads] = thread;
    s_contexts[s_num_threads] = ctx;
    s_num_threads++;
}

HostThreadContext* GetHostThreadContext(Pthread* thread) {
    if (thread == nullptr) {
        return nullptr;
    }
    if (thread == g_curthread && g_curhostthread != nullptr) [[likely]] {
        return g_curhostthread;
    }
    for (int i = 0; i < s_num_threads; i++) {
        if (s_threads[i] == thread) {
            return s_contexts[i];
        }
    }
    return nullptr;
}

ThreadState::ThreadState() {
    StubAbort("ThreadState::ThreadState");
}
void ThreadState::Collect(Pthread*) {
    StubAbort("ThreadState::Collect");
}
void ThreadState::TryCollect(Pthread*) {
    StubAbort("ThreadState::TryCollect");
}
Pthread* ThreadState::Alloc(Pthread*) {
    StubAbort("ThreadState::Alloc");
}
void ThreadState::Free(Pthread*, Pthread*) {
    StubAbort("ThreadState::Free");
}
int ThreadState::FindThread(Pthread*, bool) {
    StubAbort("ThreadState::FindThread");
}
int ThreadState::RefAdd(Pthread*, bool) {
    StubAbort("ThreadState::RefAdd");
}
void ThreadState::RefDelete(Pthread*) {
    StubAbort("ThreadState::RefDelete");
}
int ThreadState::CreateStack(PthreadAttr*) {
    StubAbort("ThreadState::CreateStack");
}

// ---- other libkernel pieces ------------------------------------------------------------------
PthreadAttr PthreadAttrDefault{};

void _thread_cleanupspecific() {
    StubAbort("_thread_cleanupspecific");
}

int PS4_SYSV_ABI posix_pthread_attr_getaffinity_np(const PthreadAttrT*, size_t, Cpuset*) {
    StubAbort("posix_pthread_attr_getaffinity_np");
}
int PS4_SYSV_ABI posix_pthread_attr_setaffinity_np(PthreadAttrT*, size_t, const Cpuset*) {
    StubAbort("posix_pthread_attr_setaffinity_np");
}

static thread_local s32 s_guest_errno;
s32* PS4_SYSV_ABI __Error() {
    return &s_guest_errno;
}
void SetPosixErrno(s32 e) {
    s_guest_errno = e;
}
s32 ErrnoToSceKernelError(s32 error) {
    return error + ORBIS_KERNEL_ERROR_UNKNOWN; // same as kernel.cpp
}

} // namespace Libraries::Kernel

// ---- emulator infrastructure ---------------------------------------------------------------
extern "C" void* _runOnAnotherStack(void*, void*, void*, void*, void*) asm("_runOnAnotherStack");
extern "C" void* _runOnAnotherStack(void*, void*, void*, void*, void*) {
    StubAbort("_runOnAnotherStack");
}

namespace Core {
NativeThread::NativeThread() = default;
NativeThread::~NativeThread() {}
int NativeThread::Create(ThreadFunc, void*, const NativeStack*) {
    StubAbort("NativeThread::Create");
}
void NativeThread::Exit() {
    StubAbort("NativeThread::Exit");
}
void NativeThread::Initialize() {
    StubAbort("NativeThread::Initialize");
}
void InitializeTLS() {
    StubAbort("InitializeTLS");
}
} // namespace Core

namespace Common {
void SetCurrentThreadName(const char*) {}
void SetThreadName(void*, const char*) {}
} // namespace Common

alignas(64) static unsigned char s_debug_state_storage[sizeof(DebugStateType::DebugStateImpl)];
DebugStateType::DebugStateImpl& DebugState =
    *reinterpret_cast<DebugStateType::DebugStateImpl*>(s_debug_state_storage);
void DebugStateType::DebugStateImpl::AddCurrentThreadToGuestList() {
    StubAbort("AddCurrentThreadToGuestList");
}
void DebugStateType::DebugStateImpl::RemoveCurrentThreadFromGuestList() {
    StubAbort("RemoveCurrentThreadFromGuestList");
}
