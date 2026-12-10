#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
struct { atomic_char v[2]; } g;
long res[6];
void *t0(void *a){
  atomic_store_explicit(&g.v[1], 1, memory_order_release);
  atomic_store_explicit(&g.v[1], 2, memory_order_relaxed);
  { char e = 0; res[0] = 100 + atomic_compare_exchange_strong_explicit(&g.v[0], &e, 3, memory_order_release, memory_order_acquire); res[1] = e; }
  res[2] = atomic_load_explicit(&g.v[1], memory_order_acquire);
  return 0; }
void *t1(void *a){
  res[3] = atomic_load_explicit(&g.v[1], memory_order_acquire);
  return 0; }
int main(){ pthread_t th[2];
  *(char*)&g.v[0] = 64;
  *(char*)&g.v[1] = 0;
  pthread_create(&th[0],0,t0,0);
  pthread_create(&th[1],0,t1,0);
  pthread_join(th[0],0);
  pthread_join(th[1],0);
  res[4] = atomic_load_explicit(&g.v[0], memory_order_relaxed);
  res[5] = atomic_load_explicit(&g.v[1], memory_order_relaxed);
  char buf[512]; int n = 0; n += snprintf(buf+n, sizeof buf - n, "OUT");
  for (int i = 0; i < 6; i++) n += snprintf(buf+n, sizeof buf - n, " %ld", res[i]);
  buf[n++] = '\n'; syscall(SYS_write, 2, buf, n);
  return 0; }
