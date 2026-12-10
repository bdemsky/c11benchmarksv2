// one writer (1 byte, then close), two readers reading once each
#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
int p[2]; atomic_int got;
void *Rd(void*a){ char b; int n=read(p[0],&b,1); atomic_fetch_add(&got,n); return 0; }
int main(){ pthread_t r1,r2; pipe(p);
  pthread_create(&r1,0,Rd,0); pthread_create(&r2,0,Rd,0);
  write(p[1],"a",1); close(p[1]);
  pthread_join(r1,0); pthread_join(r2,0); assert(atomic_load(&got)==1); return 0; }
