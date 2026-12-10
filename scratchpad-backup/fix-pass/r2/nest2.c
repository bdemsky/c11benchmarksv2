/* outer CAS retry loop (report=0) with an inner spin loop (report=1) */
#include <pthread.h>
#include <stdatomic.h>
static atomic_int x, y;
static void *t(void *arg) {
	int r = atomic_load(&x);
	for (;;) {
		while (!atomic_load(&y)) ;
		if (atomic_compare_exchange_strong(&x, &r, 42)) break;
	}
	return 0;
}
static void *u(void *arg) { atomic_store(&x, 7); return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, u, 0);
	atomic_store(&y, 1);
	pthread_join(p, 0); pthread_join(q, 0); return 0; }
