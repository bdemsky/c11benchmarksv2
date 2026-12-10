/* DIAGNOSTIC ONLY (not used for benchmark results): LD_PRELOAD shim that
   answers pthread_getaffinity_np for the calling thread via sched_getaffinity,
   so libgomp's constructor survives libmodel's integer pthread_self(). */
#define _GNU_SOURCE
#include <sched.h>
#include <pthread.h>
#include <errno.h>
int pthread_getaffinity_np(pthread_t t, size_t s, cpu_set_t *c) {
  (void)t; return sched_getaffinity(0, s, c) ? errno : 0; }
