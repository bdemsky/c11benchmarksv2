// heap reuse in -g: third thread's store to the old object, ordered before the free only by a relaxed flag
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
atomic_int *gp; atomic_int done;
void *t3(void *a){ atomic_store_explicit(gp, 7, memory_order_relaxed);
	atomic_store_explicit(&done, 1, memory_order_relaxed); return 0; }
void *t2(void *a){
	if (atomic_load_explicit(&done, memory_order_relaxed)) { free(gp);
		atomic_int *n = malloc(sizeof *n);      /* typically the same address */
		atomic_store_explicit(n, 1, memory_order_relaxed);
		assert(atomic_load_explicit(n, memory_order_relaxed) == 1);
		free(n); }
	return 0; }
int main(){ pthread_t a, b; gp = malloc(sizeof *gp); atomic_init(gp, 0);
	pthread_create(&a,0,t3,0); pthread_create(&b,0,t2,0);
	pthread_join(a,0); pthread_join(b,0); return 0; }
