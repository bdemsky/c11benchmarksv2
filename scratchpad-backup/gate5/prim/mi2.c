// heap objects holding a mutex, reused across threads through malloc/free
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <stdio.h>
#include <assert.h>
struct obj { pthread_mutex_t m; int v; };
atomic_int x;
int seen[2];
void *t(void *a) {
	long id = (long)a;
	if (id == 0) seen[0] = atomic_load(&x);
	struct obj *p = malloc(sizeof *p);
#ifndef NOINIT
	pthread_mutex_init(&p->m, NULL);
#else
	p->m = (pthread_mutex_t)PTHREAD_MUTEX_INITIALIZER;
#endif
	pthread_mutex_lock(&p->m);
	p->v = 1;
	pthread_mutex_unlock(&p->m);
	pthread_mutex_destroy(&p->m);
	free(p); printf("OUT t%ld p=%p\n", id, p);
	if (id == 1) atomic_store(&x, 1);
	return 0;
}
int main() {
	pthread_t a, b;
	pthread_create(&a, 0, t, (void*)0);
	pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0);
	pthread_join(b, 0);
	printf("OUT seen=%d\n", seen[0]);
	return 0;
}
