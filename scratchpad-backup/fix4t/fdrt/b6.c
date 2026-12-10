// reader blocked while a writer can still write (after doing something else): no deadlock
#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
int p[2]; atomic_int f;
void *R(void*a){ char c; int n=read(p[0],&c,1); assert(n==1); return 0; }
void *W(void*a){ while(!atomic_load(&f)) usleep(10); write(p[1],"x",1); return 0; }
int main(){ pthread_t r,w; pipe(p); pthread_create(&r,0,R,0); pthread_create(&w,0,W,0);
  atomic_store(&f,1); pthread_join(r,0); pthread_join(w,0); return 0; }
