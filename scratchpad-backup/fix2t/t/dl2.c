#include <pthread.h>
#include <stdatomic.h>
atomic_int st;
void *w(void *x){ atomic_store(&st, 2); return 0; }
void *t1(void *x){ while (atomic_load(&st) != 1) ; return 0; }
int main(){ pthread_t p, q, r;
	pthread_create(&p,0,t1,0);
	pthread_create(&q,0,w,0);
	pthread_create(&r,0,w,0);
	pthread_join(p,0); return 0; }
