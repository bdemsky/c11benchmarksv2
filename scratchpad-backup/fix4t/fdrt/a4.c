// dprintf / fprintf writer on a pipe, read() reader
#include <unistd.h>
#include <pthread.h>
#include <stdio.h>
#include <assert.h>
int p[2];
void *W(void*a){ dprintf(p[1],"hi"); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  char b[8]; int n = read(p[0],b,8); printf("rc=%d\n",n); assert(n==2);
  pthread_join(t,0); return 0; }
