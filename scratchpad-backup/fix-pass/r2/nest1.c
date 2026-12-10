/* outer spin loop whose deciding read precedes an inner spin loop */
#include <pthread.h>
#include <stdatomic.h>
static atomic_int x, y;
static void *t(void *arg) {
	for (;;) {
		int a = atomic_load_explicit(&x, memory_order_acquire);
		while (!atomic_load_explicit(&y, memory_order_acquire)) ;
		if (a) break;
	}
	return 0;
}
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&y, 1); atomic_store(&x, 1);
	pthread_join(p, 0); return 0; }
