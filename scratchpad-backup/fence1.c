#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
struct m { void *is_done; int bs; };
struct m M;
void *t2(void *a) {
	__atomic_store_n(&M.is_done, (void *)&M, __ATOMIC_RELEASE);
	return 0;
}
void *t3(void *a) {
	void *v;
	while (!(v = __atomic_load_n(&M.is_done, __ATOMIC_RELAXED)))
		;
	__atomic_thread_fence(__ATOMIC_ACQUIRE);
	if (M.is_done == 0) return (void*)1;
	return 0;
}
int main() {
	pthread_t a, b;
	pthread_create(&a, 0, t2, 0);
	pthread_create(&b, 0, t3, 0);
	return 0;
}
