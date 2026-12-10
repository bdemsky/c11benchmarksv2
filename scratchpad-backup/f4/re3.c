// a condition variable (and/or mutex) initialised twice at the same address
#include <pthread.h>
#include <stdio.h>
pthread_mutex_t m; pthread_cond_t c; int go;
void *t(void *a){
  pthread_mutex_lock(&m); go = 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  return 0; }
void round_(int k){ pthread_t p;
  if (k == 0 || MI) pthread_mutex_init(&m,0);
  if (k == 0 || CI) pthread_cond_init(&c,0);
  go = 0;
  pthread_create(&p,0,t,0);
  pthread_mutex_lock(&m);
  while (!go) pthread_cond_wait(&c,&m);
  pthread_mutex_unlock(&m);
  pthread_join(p,0);
}
int main(){ round_(0); round_(1); return 0; }
