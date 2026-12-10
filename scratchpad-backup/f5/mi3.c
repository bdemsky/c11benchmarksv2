// thread-local (stack) mutex with pthread_mutex_init; stacks reused by later threads
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <stdio.h>
#include <assert.h>
atomic_int x, y;
int seen[4];
void *t(void *a) {
	long id = (long)a;
	pthread_mutex_t m;
	if (id == 1) seen[1] = atomic_load(&y);
	pthread_mutex_init(&m, NULL);
	pthread_mutex_lock(&m);
	pthread_mutex_unlock(&m);
	pthread_mutex_destroy(&m);
	printf("OUT t%ld m=%p\n", id, &m);
	if (id == 0) atomic_store(&x, 1);
	if (id == 1) atomic_store(&y, 1);
	return 0;
}
void *u(void *a) { seen[2] = atomic_load(&x); atomic_store(&y, 2); return 0; }
int main() {
	pthread_t a, b, c;
	pthread_create(&a, 0, t, (void*)0);
	pthread_create(&c, 0, u, (void*)0);
	seen[0] = atomic_load(&x);
	pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0);
	pthread_join(b, 0);
	pthread_join(c, 0);
	printf("OUT seen=%d %d %d\n", seen[0], seen[1], seen[2]);
	return 0;
}
