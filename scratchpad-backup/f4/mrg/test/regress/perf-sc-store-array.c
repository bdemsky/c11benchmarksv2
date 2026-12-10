/* The first seq_cst store to each of N locations was quadratic (review
 * round 3, finding 29; fuzzrt/q1.c): obj_last_sc_map hashed addresses
 * shifted right by 4, so four ints shared a bucket and linear probing
 * merged an array's buckets into one cluster.  Location maps now use a
 * multiplicative hash. */
// TIMEOUT: 20
// EXPECT: -x1 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#define N 200000
atomic_int ints[N];
atomic_char bytes[N];
static void *thr(void *a) { return 0; }
int main() {
	pthread_t t;
	pthread_create(&t, 0, thr, 0);
	pthread_join(t, 0);
	for (int j = 0; j < N; j++)
		atomic_store(&ints[j], j);
	for (int j = 0; j < N; j++)
		atomic_store(&bytes[j], 1);
	return 0;
}
