// NL rwlocks initialized with pthread_rwlock_init (INIT) or statically; 3 threads use lock 0
#include <pthread.h>
#include <stdatomic.h>
#ifndef NL
#define NL 64
#endif
pthread_rwlock_t l[NL];
atomic_int x;
void *t(void *a) { pthread_rwlock_wrlock(&l[0]); atomic_fetch_add(&x, 1); pthread_rwlock_unlock(&l[0]); return 0; }
int main() {
	pthread_t th[3];
#ifdef INIT
	for (int i = 0; i < NL; i++) pthread_rwlock_init(&l[i], 0);
#endif
	for (int i = 0; i < 3; i++) pthread_create(&th[i], 0, t, 0);
	for (int i = 0; i < 3; i++) pthread_join(th[i], 0);
	return 0;
}
