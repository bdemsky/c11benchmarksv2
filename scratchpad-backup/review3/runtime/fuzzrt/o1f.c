#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <assert.h>
void *thr(void *a){ printf("thread-line\n"); return 0; }
int main(){ printf("before-model\n"); pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  for (int i=0;i<20000;i++) printf("line %06d of a large output xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\n", i);
  write(1, "raw-write\n", 10); puts("last-line");
#ifdef FAIL
  assert(0);
#endif
  return 0; }
