// EXPECT: -g => TruSt: complete executions: 4
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x50 => Number of buggy executions: 0
// TIMEOUT: 60
// -g: a condition variable (and mutex) initialized again at the same
// address: the init was a plain store, so the second round's waiter read
// the first round's writes and every execution blocked (0 complete,
// silently).  pthread_cond_init and pthread_mutex_init are now modelled
// stores.
#include <pthread.h>
pthread_mutex_t m; pthread_cond_t c; int go;
void *t(void *a){
  pthread_mutex_lock(&m); go = 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  return 0; }
void round_(void){ pthread_t p;
  pthread_mutex_init(&m,0); pthread_cond_init(&c,0);
  go = 0;
  pthread_create(&p,0,t,0);
  pthread_mutex_lock(&m);
  while (!go) pthread_cond_wait(&c,&m);
  pthread_mutex_unlock(&m);
  pthread_join(p,0);
}
int main(){ round_(); round_(); return 0; }
