#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
struct { atomic_long v[2]; } g;
long res[5];
void *t0(void *a){
  res[0] = atomic_exchange_explicit(&g.v[0], 1, memory_order_seq_cst);
  return 0; }
void *t1(void *a){
  res[1] = atomic_fetch_add_explicit(&g.v[1], 16, memory_order_seq_cst);
  res[2] = atomic_load_explicit(&g.v[1], memory_order_seq_cst);
  return 0; }
int main(){ pthread_t th[2];
  pthread_create(&th[0],0,t0,0);
  pthread_create(&th[1],0,t1,0);
  pthread_join(th[0],0);
  pthread_join(th[1],0);
  res[3] = atomic_load_explicit(&g.v[0], memory_order_relaxed);
  res[4] = atomic_load_explicit(&g.v[1], memory_order_relaxed);
  char buf[512]; int n = 0; n += snprintf(buf+n, sizeof buf - n, "OUT");
  for (int i = 0; i < 5; i++) n += snprintf(buf+n, sizeof buf - n, " %ld", res[i]);
  buf[n++] = '\n'; syscall(SYS_write, 2, buf, n);
  return 0; }
