#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int v[2];
pthread_mutex_t m=PTHREAD_MUTEX_INITIALIZER; int pl;
void *t0(void *a){ int r=0,e; (void)e;
  r=atomic_load(&v[1]);
  pthread_mutex_lock(&m); atomic_store(&v[0],pl); pthread_mutex_unlock(&m);
  r=atomic_load(&v[0]);
  {e=0; while(!atomic_compare_exchange_strong(&v[1],&e,1)) e=0;}
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  atomic_store(&v[1],2);
  while (atomic_load(&v[0]) != 1) ;
  pthread_mutex_lock(&m); atomic_store(&v[1],pl); pthread_mutex_unlock(&m);
  atomic_store(&v[0],1);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  return 0;}
