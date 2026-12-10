/* Workaround for tool problem T3 (repro/gettid.cc): under C11Tester,
 * gettid() returns the same id for model threads that are alive at the same
 * time, while pthread_self() is per model thread.  RocksDB's
 * PosixEnv::GetThreadID() uses gettid() to recognise the LockWAL() owner, so
 * this preload derives a per-thread id from pthread_self() instead.  The id
 * is only used for equality by the tests that need this shim. */
#define _GNU_SOURCE
#include <pthread.h>
#include <stdint.h>
#include <sys/types.h>
pid_t gettid(void) {
  uintptr_t s = (uintptr_t)pthread_self();
  return (pid_t)((s ^ (s >> 30) ^ (s >> 60)) & 0x3fffffff) | 0x40000000;
}
