/* Minimal repro: the program parses its own argv with getopt() before the first
 * pthread_create; C11Tester then parses $C11TESTER with getopt_long() without
 * resetting optind, so its options are silently ignored (default -x10). */
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <unistd.h>
atomic_int x;
static void *f(void *a) { atomic_fetch_add(&x, 1); return 0; }
int main(int argc, char **argv) {
  int c;
  while ((c = getopt(argc, argv, "o:f")) != -1) {}
  pthread_t t; pthread_create(&t, 0, f, 0); pthread_join(t, 0);
  return 0;
}
