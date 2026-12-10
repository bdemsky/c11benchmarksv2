// plain store by a thread, then atomic store by another after sync; reader synced with the atomic store must not see the plain value
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdatomic.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
atomic_int x, s1, s2; pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int stage;
void *t1(void *a){ pthread_mutex_lock(&m); *(int*)&x = 5; stage = 1; pthread_mutex_unlock(&m); return 0; }
void *t2(void *a){ for(;;){ pthread_mutex_lock(&m); int s = stage; if (s==1) { atomic_store_explicit(&x, 6, memory_order_relaxed); stage=2; pthread_mutex_unlock(&m); break; } pthread_mutex_unlock(&m); sched_yield(); } atomic_store(&s2,1); return 0; }
void *t3(void *a){ if (atomic_load(&s2)) { int v = atomic_load_explicit(&x, memory_order_relaxed); if (v != 6) BUG("x=%d\n", v); }
  else { int v = atomic_load_explicit(&x, memory_order_relaxed); (void)v; } return 0; }
int main(){ pthread_t a,b,c; pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0); pthread_create(&c,0,t3,0);
  pthread_join(a,0); pthread_join(b,0); pthread_join(c,0); return 0; }
