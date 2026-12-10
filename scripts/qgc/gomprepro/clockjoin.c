/* C11Tester repro: pthread_clockjoin_np (used by Qt6 QThread::wait) is not
   intercepted; glibc receives libmodel's integer pthread_t and segfaults. */
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <time.h>
static void *f(void *a) { return a; }
int main(void) {
  pthread_t t; pthread_create(&t, NULL, f, NULL);
  int r = pthread_clockjoin_np(t, NULL, CLOCK_MONOTONIC, NULL);
  printf("clockjoin=%d\n", r); return r; }
