// EXPECT: -g => TruSt: buggy executions: [1-9]
// pthread_tryjoin_np in -g answered by the physical schedule (-g runs the
// smallest thread first), so it always returned EBUSY here and the
// success path (and its assertion) was never explored.
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <assert.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
	int r = pthread_tryjoin_np(a, 0);
	assert(r == 0 || r == EBUSY);
	assert(r == EBUSY);	/* fails when t finished first */
	pthread_join(a,0);
	return 0; }
