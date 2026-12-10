// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x30 => Number of buggy executions: 0
// Readers must share the lock however many there are: the readers here
// wait for each other inside the read section.  A thread's lock word used
// to be its runtime id mod 8, so readers whose ids were equal mod 8 excluded
// each other.  With NHELP=13 the helper threads use up the private words and
// R1 and R2 share word 0.  Read locks also nest.
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#ifndef NHELP
#define NHELP 13
#endif
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
atomic_int in;
int data;
void *nop(void *a){ return 0; }
void *R(void *a){
	pthread_rwlock_rdlock(&rw);
	pthread_rwlock_rdlock(&rw);
	int v = data;
	atomic_fetch_add(&in, 1);
	while (atomic_load(&in) < 2)	/* both readers inside at once */
		;
	pthread_rwlock_unlock(&rw);
	pthread_rwlock_unlock(&rw);
	return 0; }
int main(){
	for (int i = 0; i < NHELP; i++) { pthread_t t; pthread_create(&t,0,nop,0); pthread_join(t,0); }
	pthread_t r1, r2;
	pthread_create(&r1,0,R,0); pthread_create(&r2,0,R,0);
	pthread_rwlock_wrlock(&rw);
	data = 1;
	pthread_rwlock_unlock(&rw);
	pthread_join(r1,0); pthread_join(r2,0);
	return 0; }
