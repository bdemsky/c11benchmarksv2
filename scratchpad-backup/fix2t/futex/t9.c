// Drepper futex mutex, 3 threads
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_int m; int cnt;
#ifndef N
#define N 2
#endif
static void lock(void){ int c=0; if (atomic_compare_exchange_strong(&m,&c,1)) return;
  if (c!=2) c = atomic_exchange(&m,2);
  while (c!=0){ syscall(SYS_futex,&m,FUTEX_WAIT_PRIVATE,2,0,0,0); c = atomic_exchange(&m,2);} }
static void unlock(void){ if (atomic_fetch_sub(&m,1)!=1){ atomic_store(&m,0); syscall(SYS_futex,&m,FUTEX_WAKE_PRIVATE,1,0,0,0);} }
void *t(void *a){ lock(); cnt++; unlock(); return 0; }
int main(){ pthread_t x[N]; for(int i=0;i<N;i++) pthread_create(&x[i],0,t,0);
  for(int i=0;i<N;i++) pthread_join(x[i],0); assert(cnt==N); return 0; }
