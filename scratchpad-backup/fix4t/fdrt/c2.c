// eventfd used as a semaphore by two consumers; producer posts 2
#include <unistd.h>
#include <sys/eventfd.h>
#include <pthread.h>
#include <stdint.h>
#include <assert.h>
int e;
void *Rd(void*a){ uint64_t v; int n=read(e,&v,8); assert(n==8 && v==1); return 0; }
int main(){ pthread_t r1,r2; e=eventfd(0,EFD_SEMAPHORE);
  pthread_create(&r1,0,Rd,0); pthread_create(&r2,0,Rd,0);
  uint64_t two=2; write(e,&two,8);
  pthread_join(r1,0); pthread_join(r2,0); return 0; }
