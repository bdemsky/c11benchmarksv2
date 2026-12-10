#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
struct S { pthread_mutex_t m; pthread_cond_t c; atomic_int r; int d; };
atomic_int g;
void *t(void *a){ for(int i=0;i<100;i++){ struct S *s = malloc(sizeof *s); pthread_mutex_init(&s->m,0); pthread_cond_init(&s->c,0); atomic_init(&s->r,1);
  pthread_mutex_lock(&s->m); s->d=i; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
  pthread_mutex_lock(&s->m); assert(s->d==i); pthread_mutex_unlock(&s->m);
  atomic_fetch_add(&s->r,1); assert(atomic_load(&s->r)==2); pthread_mutex_destroy(&s->m); free(s); atomic_fetch_add(&g,1);} return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t,0); pthread_join(a,0); pthread_join(b,0); return 0; }
