// EXPECT: -x500 => Number of buggy executions: 0
// TIMEOUT: 300
// Fuzzing: a writer that fails its trywrlock while another writer waits
// for readers probes the readers' word with an RMW (adding 0).  The
// readers' nested lock was a plain store, so the probe could read the
// older count and be ordered before the store: it wrote that stale count
// back to memory after the readers had unlocked, and the waiting writer,
// whose futex-style wait compares memory, waited forever (a false
// deadlock in about 1% of executions).  Every write of a lock word is now
// an RMW in fuzzing.
#include <pthread.h>
#include <errno.h>
#include <time.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int x;
void *rd(void *a){
	pthread_rwlock_rdlock(&rw); pthread_rwlock_rdlock(&rw);
	int v = x;
	pthread_rwlock_unlock(&rw); pthread_rwlock_unlock(&rw);
	return 0; }
void *wr(void *a){
	pthread_rwlock_wrlock(&rw); x++; pthread_rwlock_unlock(&rw);
	return 0; }
void *tw(void *a){
	if (pthread_rwlock_trywrlock(&rw) == 0) { x++; pthread_rwlock_unlock(&rw); }
	return 0; }
int main(){ pthread_t a, b, c;
	pthread_create(&a,0,rd,0); pthread_create(&b,0,wr,0); pthread_create(&c,0,tw,0);
	pthread_join(a,0); pthread_join(b,0); pthread_join(c,0); return 0; }
