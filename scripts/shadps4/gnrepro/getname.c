/* C11Tester repro: pthread_getname_np(pthread_self(), ...) segfaults in glibc,
   because libmodel's pthread_self() returns an integer thread id (shadPS4's
   logger calls this from main before any thread exists). */
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
int main(void) { char n[32]; int r = pthread_getname_np(pthread_self(), n, sizeof n);
  printf("r=%d name=%s\n", r, n); return 0; }
