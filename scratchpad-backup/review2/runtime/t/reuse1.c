// heap reuse in -g: a new object at a recycled address must not see the old object's stores
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
_Atomic(atomic_int *) gp;
void *t1(void *a){ atomic_int *p = malloc(sizeof *p); atomic_init(p, 0);
	atomic_store_explicit(p, 7, memory_order_relaxed);
	atomic_store_explicit(&gp, p, memory_order_relaxed); return 0; }
void *t2(void *a){ atomic_int *q = atomic_load_explicit(&gp, memory_order_relaxed);
	if (q) { free(q);
		atomic_int *n = malloc(sizeof *n);      /* typically the same address */
		atomic_init(n, 1);
		assert(atomic_load_explicit(n, memory_order_relaxed) == 1);
		free(n); }
	return 0; }
int main(){ pthread_t a, b; pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
	pthread_join(a,0); pthread_join(b,0); return 0; }
