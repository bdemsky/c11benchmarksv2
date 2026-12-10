// a mutex+condvar pair re-initialised at the same address (stack frame used twice)
#include <pthread.h>
#include <stdio.h>
struct S { pthread_mutex_t m; pthread_cond_t c; int go; };
void *t(void *a){ struct S *s = a;
  pthread_mutex_lock(&s->m); s->go = 1; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
  return 0; }
__attribute__((noinline)) void round_(void){ struct S s; pthread_t p;
  pthread_mutex_init(&s.m,0);
#ifndef NOCOND
  pthread_cond_init(&s.c,0);
#endif
  s.go = 0;
  pthread_create(&p,0,t,&s);
  pthread_mutex_lock(&s.m);
#ifndef NOCOND
  while (!s.go) pthread_cond_wait(&s.c,&s.m);
#endif
  pthread_mutex_unlock(&s.m);
  pthread_join(p,0);
#ifdef DESTROY
  pthread_cond_destroy(&s.c); pthread_mutex_destroy(&s.m);
#endif
}
int main(){ round_();
#ifndef ONE
 round_();
#endif
 return 0; }
