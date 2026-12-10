// ABBA with futex mutexes
#include <pthread.h>
#include <stdatomic.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_int A, B;
static void lock(atomic_int *m){ int c=0; if (atomic_compare_exchange_strong(m,&c,1)) return;
  if (c!=2) c = atomic_exchange(m,2);
  while (c!=0){ syscall(SYS_futex,m,FUTEX_WAIT_PRIVATE,2,0,0,0); c = atomic_exchange(m,2);} }
static void unlock(atomic_int *m){ if (atomic_fetch_sub(m,1)!=1){ atomic_store(m,0); syscall(SYS_futex,m,FUTEX_WAKE_PRIVATE,1,0,0,0);} }
void *t1(void *a){ lock(&A); lock(&B); unlock(&B); unlock(&A); return 0; }
void *t2(void *a){ lock(&B); lock(&A); unlock(&A); unlock(&B); return 0; }
int main(){ pthread_t x,y; pthread_create(&x,0,t1,0); pthread_create(&y,0,t2,0);
  pthread_join(x,0); pthread_join(y,0); return 0; }
