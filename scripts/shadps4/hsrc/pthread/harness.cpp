// Harness for src/core/libraries/kernel/threads/pthread.cpp (shadPS4 libkernel pthreads).
//
// Exercised API (all real code from the program's tree):
//   * posix_pthread_once            (pthread.cpp)  - exported to guests as pthread_once /
//                                                    scePthreadOnce
//   * posix_pthread_self            (pthread.cpp)
//   * Pthread::QueueSignal / ConsumeSignal / FindPendingSignal / IsSignalBlocked /
//     SetGuestSigmask / GetGuestSigmask / HasDeliverableSignal / HasPendingSignal
//                                   (pthread.cpp), reached through their callers in the
//                                   program, the guest exports posix_pthread_kill,
//                                   posix_sigwait and posix_pthread_sigmask (exception.cpp,
//                                   compiled unchanged).
//
// Each harness thread is set up like RunThread() in pthread.cpp sets up a guest thread: it
// installs its Pthread record in g_curthread and its HostThreadContext in g_curhostthread.
//
// Threads:
//   W  (waiter):    pthread_once x2, pthread_sigmask(SIG_BLOCK, {USR1, USR2}),
//                   sigwait({USR1, USR2}) x4, pthread_self
//   P1 (producer):  pthread_once, pthread_kill(W, USR1) x2, pthread_once
//   P2 (producer):  pthread_once, pthread_kill(W, USR2), pthread_kill(W, USR1), pthread_once
#include <cstdio>
#include <cstdlib>
#include <memory>
#include <thread>

#include "core/libraries/kernel/orbis_error.h"
#include "core/libraries/kernel/threads/exception.h"
#include "core/libraries/kernel/threads/exception_codes.h"
#include "core/libraries/kernel/threads/pthread.h"

#include "harness_threads.h"

namespace Libraries::Kernel {
// Guest exports defined in pthread.cpp / exception.cpp (no header declares them).
int PS4_SYSV_ABI posix_pthread_once(PthreadOnce* once_control, void PS4_SYSV_ABI (*init)());
PthreadT PS4_SYSV_ABI posix_pthread_self();
s32 PS4_SYSV_ABI posix_pthread_kill(PthreadT thread, s32 sig);
s32 PS4_SYSV_ABI posix_sigwait(const Sigset* set, s32* sig);
s32 PS4_SYSV_ABI posix_pthread_sigmask(s32 how, const Sigset* set, Sigset* oset);
} // namespace Libraries::Kernel

using namespace Libraries::Kernel;

#define CHECK(cond)                                                                                \
    do {                                                                                           \
        if (!(cond)) {                                                                             \
            std::fprintf(stderr, "harness assertion failed: %s (%s:%d)\n", #cond, __FILE__,         \
                         __LINE__);                                                                \
            std::abort();                                                                          \
        }                                                                                          \
    } while (0)

namespace {

constexpr int kKillsP1Usr1 = 2;
constexpr int kKillsP2Usr1 = 1;
constexpr int kKillsP2Usr2 = 1;
constexpr int kTotalKills = kKillsP1Usr1 + kKillsP2Usr1 + kKillsP2Usr2;

struct GuestThread {
    std::unique_ptr<Pthread> pthread;
    std::unique_ptr<HostThreadContext> ctx;
};

GuestThread g_w, g_p1, g_p2;

// PTHREAD_ONCE_INIT: state NeverDone (0), mutex null.
PthreadOnce g_once{};
// Plain (non-atomic) data written by the once routine: pthread_once guarantees that the init
// routine has completed before any call returns.
int g_init_calls = 0;
int g_init_value = 0;

void PS4_SYSV_ABI InitRoutine() {
    g_init_calls++;
    g_init_value = 42;
}

void CallOnce() {
    CHECK(posix_pthread_once(&g_once, &InitRoutine) == 0);
    CHECK(g_init_calls == 1);
    CHECK(g_init_value == 42);
}

void SetupGuestThread(GuestThread& t, s64 tid) {
    t.pthread = std::make_unique<Pthread>();
    t.ctx = std::make_unique<HostThreadContext>();
    t.pthread->tid = tid;
    t.pthread->cancel_enable = true;
    t.pthread->state = PthreadState::Running;
    t.pthread->refcount = 1;
    HarnessRegisterThread(t.pthread.get(), t.ctx.get());
}

void EnterGuestThread(GuestThread& t) {
    // As RunThread() in pthread.cpp does for a new guest thread.
    g_curthread = t.pthread.get();
    g_curhostthread = t.ctx.get();
}

Sigset WaitSet() {
    Sigset set{};
    posix_sigemptyset(&set);
    posix_sigaddset(&set, POSIX_SIGUSR1);
    posix_sigaddset(&set, POSIX_SIGUSR2);
    return set;
}

int g_received_usr1 = 0; // written by W only, read by main after join
int g_received_usr2 = 0;

void Waiter() {
    EnterGuestThread(g_w);
    CallOnce();

    const Sigset set = WaitSet();
    Sigset old{};
    CHECK(posix_pthread_sigmask(POSIX_SIG_BLOCK, &set, &old) == ORBIS_OK);
    CHECK(posix_sigismember(&old, POSIX_SIGUSR1) == 0);
    CHECK(posix_sigismember(&old, POSIX_SIGUSR2) == 0);

    for (int i = 0; i < kTotalKills; i++) {
        s32 sig = 0;
        CHECK(posix_sigwait(&set, &sig) == ORBIS_OK);
        CHECK(sig == POSIX_SIGUSR1 || sig == POSIX_SIGUSR2);
        if (sig == POSIX_SIGUSR1) {
            g_received_usr1++;
        } else {
            g_received_usr2++;
        }
    }

    CHECK(posix_pthread_self() == g_w.pthread.get());
    CallOnce();
}

void Producer1() {
    EnterGuestThread(g_p1);
    CallOnce();
    for (int i = 0; i < kKillsP1Usr1; i++) {
        CHECK(posix_pthread_kill(g_w.pthread.get(), POSIX_SIGUSR1) == ORBIS_OK);
    }
    CHECK(posix_pthread_self() == g_p1.pthread.get());
    CallOnce();
}

void Producer2() {
    EnterGuestThread(g_p2);
    CallOnce();
    for (int i = 0; i < kKillsP2Usr2; i++) {
        CHECK(posix_pthread_kill(g_w.pthread.get(), POSIX_SIGUSR2) == ORBIS_OK);
    }
    for (int i = 0; i < kKillsP2Usr1; i++) {
        CHECK(posix_pthread_kill(g_w.pthread.get(), POSIX_SIGUSR1) == ORBIS_OK);
    }
    CallOnce();
}

} // namespace

int main() {
    SetupGuestThread(g_w, 100002);
    SetupGuestThread(g_p1, 100003);
    SetupGuestThread(g_p2, 100004);

    std::thread w(Waiter);
    std::thread p1(Producer1);
    std::thread p2(Producer2);
    w.join();
    p1.join();
    p2.join();

    // Every signal sent with pthread_kill was received exactly once by sigwait.
    CHECK(g_received_usr1 == kKillsP1Usr1 + kKillsP2Usr1);
    CHECK(g_received_usr2 == kKillsP2Usr2);
    // Nothing is left pending on the waiter, and the once routine ran exactly once.
    CHECK(!g_w.pthread->HasPendingSignal());
    CHECK(g_init_calls == 1);
    return 0;
}
