/* A guarded read (inc; read; dec; retry while not ready), called twice:
 * the FAI ZNE shapes matched it although the loop exits after dec, and the
 * thread blocked in an iteration that leaves the loop (-g: 0 complete,
 * 1 blocked, assertion missed). */
// EXPECT: -g => Program has hit assertion
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int active, data, out;
static inline int read_guarded(void) {
	int v;
	do {
		atomic_fetch_add(&active, 1);
		v = atomic_load(&data);
		atomic_fetch_sub(&active, 1);
	} while (v == 0);
	return v;
}
static void *t(void *arg) {
	int a = read_guarded();
	int b = read_guarded();
	atomic_store(&out, a + b);
	return 0; }
int main(void) { pthread_t p; atomic_store(&data, 1); pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);  /* fails in every real run (out == 2) */
	return 0; }
