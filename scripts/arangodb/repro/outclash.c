/* Two C11Tester runs started in the same directory from separate containers
   (bin/dk: each gets PID 1-ish numbering, so the same getpid()) share the
   program-output file ./C11FuzzerTmp<pid> (common.cc redirect_output): each run's
   "Program output from execution N" shows the other run's output. */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
static void *f(void *a) { return a; }
int main(int argc, char **argv) {
  pthread_t t; pthread_create(&t, 0, f, 0); pthread_join(t, 0);
  for (int i = 0; i < 20; i++) { printf("I am run %s line %d\n", argv[1], i); fflush(stdout); usleep(20000); }
  return 0;
}
