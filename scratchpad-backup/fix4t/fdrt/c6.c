// same with an EFD_SEMAPHORE eventfd
#include <unistd.h>
#include <sys/eventfd.h>
#include <stdint.h>
#include <pthread.h>
#include <assert.h>
int e;
void *Rd(void*a){ uint64_t v; int n=read(e,&v,8); assert(n==8); return 0; }
void *Wr(void*a){ uint64_t one=1; write(e,&one,8); write(e,&one,8); return 0; }
int main(){ pthread_t r1,r2,w; e=eventfd(0,EFD_SEMAPHORE);
  pthread_create(&r1,0,Rd,0); pthread_create(&r2,0,Rd,0); pthread_create(&w,0,Wr,0);
  pthread_join(r1,0); pthread_join(r2,0); pthread_join(w,0); return 0; }
