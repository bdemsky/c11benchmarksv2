#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int flag, items, got, w1, w2, ready, done;
#define RUN3(A,B,C) int main(){ pthread_t a,b,d; pthread_create(&a,0,A,0); pthread_create(&b,0,B,0); pthread_create(&d,0,C,0); pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); return 0; }
#define RUN2(A,B) int main(){ pthread_t a,b; pthread_create(&a,0,A,0); pthread_create(&b,0,B,0); pthread_join(a,0); pthread_join(b,0); return 0; }
#define RUN4(A,B,C,D) int main(){ pthread_t a,b,d,e; pthread_create(&a,0,A,0); pthread_create(&b,0,B,0); pthread_create(&d,0,C,0); pthread_create(&e,0,D,0); pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); pthread_join(e,0); return 0; }
void *wa(void *a){ pthread_mutex_lock(&m); pthread_cond_wait(&c,&m); w1=1; pthread_mutex_unlock(&m); return 0; }
void *wb(void *a){ pthread_mutex_lock(&m); pthread_cond_wait(&c,&m); w2=1; pthread_mutex_unlock(&m); return 0; }
void *sig(void *a){ pthread_mutex_lock(&m); pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
void *bc(void *a){ pthread_mutex_lock(&m); pthread_cond_broadcast(&c); pthread_mutex_unlock(&m); return 0; }
void *sig2u(void *a){ pthread_cond_signal(&c); pthread_cond_signal(&c); return 0; }
void *sig2l(void *a){ pthread_mutex_lock(&m); pthread_cond_signal(&c); pthread_mutex_unlock(&m); pthread_mutex_lock(&m); pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
void *cons(void *a){ pthread_mutex_lock(&m); while (items==0) pthread_cond_wait(&c,&m); items--; got++; pthread_mutex_unlock(&m); return 0; }
void *prod(void *a){ pthread_mutex_lock(&m); items++; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
void *ew(void *a){ pthread_mutex_lock(&m); int r=ready; pthread_mutex_unlock(&m); if(!r){ pthread_mutex_lock(&m); pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m);} done=1; return 0; }
void *es(void *a){ pthread_mutex_lock(&m); ready=1; pthread_mutex_unlock(&m); pthread_cond_signal(&c); return 0; }
void *e2c(void *a){ pthread_mutex_lock(&m); if (items==0) pthread_cond_wait(&c,&m); assert(items>0); items--; pthread_mutex_unlock(&m); return 0; }

RUN4(cons,cons,prod,prod)
