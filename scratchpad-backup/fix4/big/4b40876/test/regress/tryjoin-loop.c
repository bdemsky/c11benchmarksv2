// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x10 => Number of buggy executions: 0
// A tryjoin retry loop ends in -g: a repeated EBUSY with no write in
// between blocks (see tryjoin.c).
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <assert.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
	while (pthread_tryjoin_np(a, 0) == EBUSY)
		;
	assert(atomic_load(&x) == 1);
	return 0; }
