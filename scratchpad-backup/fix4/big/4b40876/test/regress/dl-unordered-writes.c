// EXPECT: -g => Deadlock detected
// t spins until st is 1, but both writers store 2 and are unordered in
// modification order.  The deadlock check required the write a blocked
// read reads to be mo-after every other write, which neither is here, so
// the non-termination (GenMC --check-liveness reports it) was missed
// (review round 2, finding 12).  It now asks whether the write is last in
// some linearization of mo (no write known to be mo-after it).
#include <pthread.h>
#include <stdatomic.h>
atomic_int st;
void *w(void *x){ atomic_store(&st, 2); return 0; }
void *t1(void *x){ while (atomic_load(&st) != 1) ; return 0; }
int main(){ pthread_t p, q, r;
	pthread_create(&p, 0, t1, 0);
	pthread_create(&q, 0, w, 0);
	pthread_create(&r, 0, w, 0);
	pthread_join(p, 0); return 0; }
