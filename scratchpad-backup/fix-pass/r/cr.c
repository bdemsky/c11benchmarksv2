/* A CAS retry loop whose expected value is carried over from the failed
 * CAS (r = x; while (!CAS(&x, &r, 42));) is not a spin loop: the failed
 * CAS hands the value it read to the next iteration, whose CAS can then
 * succeed.  CDSPass marked it, so -g blocked thread 1 after one failed CAS
 * and explored 2 complete executions instead of GenMC's 3 (GenMC's
 * saver/spin-cas5 without its dead counter; in -g, the blocked thread
 * also looked stuck although it reads the latest write).  See also
 * pass-spin-cas-order.c. */
// EXPECT: -g -v1 => TruSt: complete executions: 3$
// EXPECT: -g => TruSt: blocked executions: 0
#include <stdatomic.h>
#include <pthread.h>
atomic_int x;
void *thread_1(void *unused)
{
	int r = x;
	while (!atomic_compare_exchange_strong(&x, &r, 42))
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
