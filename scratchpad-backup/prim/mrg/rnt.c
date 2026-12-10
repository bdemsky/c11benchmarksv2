// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x30 => Number of buggy executions: 0
// A thread nests read locks (POSIX allows it) while a writer waits:
// it used to block on its own lock word (a livelock in fuzzing, a false
// deadlock in -g).  The timed and clock variants, which used to go to
// glibc's implementation on the model's lock words, time out or succeed.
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
void *timed(void *a){
	struct timespec past, mono;
	clock_gettime(CLOCK_REALTIME, &past); past.tv_sec -= 1;
	clock_gettime(CLOCK_MONOTONIC, &mono); mono.tv_sec -= 1;
	int r = pthread_rwlock_timedwrlock(&rw, &past);
	assert(r == 0 || r == ETIMEDOUT);
	if (r == 0) { x++; pthread_rwlock_unlock(&rw); }
	r = pthread_rwlock_clockrdlock(&rw, CLOCK_MONOTONIC, &mono);
	assert(r == 0 || r == ETIMEDOUT);
	if (r == 0) { int v = x; pthread_rwlock_unlock(&rw); }
	return 0; }
int main(){ pthread_t a, b, c;
	pthread_create(&a,0,rd,0); pthread_create(&b,0,wr,0); pthread_create(&c,0,timed,0);
	pthread_join(a,0); pthread_join(b,0); pthread_join(c,0); return 0; }
