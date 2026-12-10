/* GenMC's saver/spin-cas8: the load before the CAS retry loop (seq_cst)
 * and the CAS (acq_rel) read with different orderings, so the loop-carried
 * expected value is not related to the CAS, and GenMC refuses the
 * spin-assume transformation.  CDSPass did not compare orderings and
 * marked the loop: 2 complete executions in -g instead of GenMC's 3. */
// EXPECT: -g -v1 => TruSt: complete executions: 3$
// EXPECT: -g => TruSt: blocked executions: 0
#include <stdatomic.h>
#include <pthread.h>
atomic_int x;
void *thread_1(void *unused)
{
	int r = x;
	while (!atomic_compare_exchange_strong_explicit(&x, &r, 42, memory_order_acq_rel,
							memory_order_acq_rel))
		;
	return NULL;
}
void *thread_2(void *unused)
{
	x = 1;
	return NULL;
}
int main()
{
	pthread_t t1, t2;
	pthread_create(&t1, NULL, thread_1, NULL);
	pthread_create(&t2, NULL, thread_2, NULL);
	return 0;
}
