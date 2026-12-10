// EXPECT: -g => TruSt: complete executions: [1-9].*
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x30 => Number of buggy executions: 0
// Readers must share the lock however many there are, also readers
// beyond the 13 threads that have a lock word of their own (they share
// word 0), and also a thread nesting read locks; a writer excludes all.
// Readers whose runtime ids were equal mod 8 used to exclude each other.
// The 13 helper threads use up the private words, so R1 and R2 share.
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
atomic_int in;
void *nop(void *a){ return 0; }
void *R(void *a){
	pthread_rwlock_rdlock(&rw);
	pthread_rwlock_rdlock(&rw);
	atomic_fetch_add(&in, 1);
	while (atomic_load(&in) < 2)	/* both readers inside at once */
		;
	pthread_rwlock_unlock(&rw);
	atomic_fetch_sub(&in, 1);
	pthread_rwlock_unlock(&rw);
	return 0; }
void *Wr(void *a){
	pthread_rwlock_wrlock(&rw);
	assert(atomic_load(&in) == 0);
	pthread_rwlock_unlock(&rw);
	return 0; }
int main(){
	for (int i = 0; i < 3; i++) { pthread_t t; pthread_create(&t,0,nop,0); pthread_join(t,0); }
	pthread_t r1, r2, w;
	pthread_create(&r1,0,R,0); pthread_create(&r2,0,R,0); pthread_create(&w,0,Wr,0);
	pthread_join(r1,0); pthread_join(r2,0); pthread_join(w,0);
	return 0; }
