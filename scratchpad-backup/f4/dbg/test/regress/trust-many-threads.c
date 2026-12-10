// EXPECT: -g => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
// -g aborted ("too many threads") once an execution had created 62
// threads, even when each was joined before the next was created: the
// porf views had a fixed stride of 64 canonical ids (review round 2,
// finding 17).  The stride now grows.  The last two threads race, so
// revisits involve canonical ids above 64.
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
void *w(void *a){ atomic_fetch_add(&x, 1); return 0; }
int main(){
	for (int i = 0; i < 70; i++) { pthread_t t; pthread_create(&t, 0, w, 0); pthread_join(t, 0); }
	pthread_t a, b;
	pthread_create(&a, 0, w, 0); pthread_create(&b, 0, w, 0);
	pthread_join(a, 0); pthread_join(b, 0);
	assert(atomic_load(&x) == 72);
	return 0; }
