/* GenMC's saver/spin-cas5 without its dead counter (clang deletes it):
 * r = x; while (!CAS(&x, &r, 42));  By default CDSPass marks the loop as
 * GenMC's rule does (2 complete executions, one blocked after a failed
 * CAS), but with cds_spin_begin(0): the blocked thread's reads are the
 * latest writes although its next CAS would succeed, so the runtime must
 * not report it as a deadlock.  See pass-spin-cas-retry.c for the strict
 * rule. */
// EXPECT: -g -v1 => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => Number of buggy executions: 0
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
