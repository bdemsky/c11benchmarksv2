#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <unistd.h>
#include <stdio.h>
#include <sys/syscall.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ for(int i=3;i<1024;i++) close(i); syscall(SYS_close_range, 3, ~0U, 0);
 pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0); assert(v==0); return 0;}
