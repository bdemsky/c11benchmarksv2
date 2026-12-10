/* A CAS retry loop whose expected value is carried over from the failed
 * CAS (r = x; while (!CAS(&x, &r, 42));).  GenMC's spin-assume treats it as
 * a spin loop and blocks the thread after a failed CAS (2 complete
 * executions here, as for GenMC's saver/spin-cas2), although the next
 * iteration's CAS could succeed; GenMC's saver/spin-cas5 gets 3 only
 * because a counter phi, which clang deletes, makes GenMC refuse it.
 * By default CDSPass follows GenMC; -cds-strict-cas-retry does not mark
 * such loops (3 complete executions, no thread left blocked).
 * CFLAGS needs the runner to substitute @CDSPASS@. */
// CFLAGS: -Xclang -load -Xclang @CDSPASS@ -mllvm -cds-strict-cas-retry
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
