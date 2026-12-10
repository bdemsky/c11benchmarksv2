// one writer (NB bytes, then close), two readers draining until EOF
#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#ifndef NB
#define NB 1
#endif
#ifndef RS
#define RS 1
#endif
int p[2]; atomic_int got;
void *Rd(void*a){ char b[4]; int n, tot=0; while ((n=read(p[0],b,RS))>0) tot+=n; atomic_fetch_add(&got,tot); return 0; }
int main(){ pthread_t r1,r2; pipe(p);
  pthread_create(&r1,0,Rd,0); pthread_create(&r2,0,Rd,0);
  write(p[1],"abcd",NB); close(p[1]);
  pthread_join(r1,0); pthread_join(r2,0); assert(atomic_load(&got)==NB); return 0; }
