#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
struct { atomic_int v[1]; } g;
long res[4];
void *t0(void *a){
  atomic_store_explicit(&g.v[0], 1, memory_order_release);
  { int e = 0; res[0] = 100 + atomic_compare_exchange_strong_explicit(&g.v[0], &e, 2, memory_order_relaxed, memory_order_acquire); res[1] = e; }
  return 0; }
void *t1(void *a){
  atomic_store_explicit(&g.v[0], 3, memory_order_relaxed);
  return 0; }
void *t2(void *a){
  atomic_store_explicit(&g.v[0], 4, memory_order_relaxed);
  atomic_store_explicit(&g.v[0], 5, memory_order_relaxed);
  res[2] = atomic_load_explicit(&g.v[0], memory_order_relaxed);
  return 0; }
int main(){ pthread_t th[3];
  pthread_create(&th[0],0,t0,0);
  pthread_create(&th[1],0,t1,0);
  pthread_create(&th[2],0,t2,0);
  pthread_join(th[0],0);
  pthread_join(th[1],0);
  pthread_join(th[2],0);
  res[3] = atomic_load_explicit(&g.v[0], memory_order_relaxed);
  char buf[512]; int n = 0; n += snprintf(buf+n, sizeof buf - n, "OUT");
  for (int i = 0; i < 4; i++) n += snprintf(buf+n, sizeof buf - n, " %ld", res[i]);
  buf[n++] = '\n'; syscall(SYS_write, 2, buf, n);
  return 0; }
