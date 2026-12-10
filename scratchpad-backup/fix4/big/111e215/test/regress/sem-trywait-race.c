// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x50 => Number of buggy executions: 0
// Two sem_trywait()s on a count of 2 must both succeed.  In -g a trywait
// whose CAS lost the race with the other one returned EAGAIN although the
// count was still 1.
#include <pthread.h>
#include <semaphore.h>
#include <assert.h>
sem_t s;
int ok[2];
void *t(void *a){ ok[(long)a] = (sem_trywait(&s)==0); return 0; }
int main(){ pthread_t a,b; sem_init(&s,0,2);
 pthread_create(&a,0,t,(void*)0); pthread_create(&b,0,t,(void*)1);
 pthread_join(a,0); pthread_join(b,0);
 assert(ok[0] && ok[1]); return 0; }
