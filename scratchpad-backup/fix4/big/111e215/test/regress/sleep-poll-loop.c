// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x20 => Number of buggy executions: 0
// Polling loops that sleep or yield between reads of a flag (review round
// 2, finding 2).  CDSPass does not treat a loop with a call as a spin
// loop, so in -g these never terminated.  Sleep, yield and poll with no
// descriptors are now timed waits that always time out: a sleep that
// repeats at the same call site with no write since blocks (after -T
// timeouts), like a spin loop.  A loop of sleeps that reads nothing runs
// to its end.
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
#include <unistd.h>
#include <poll.h>
#include <time.h>
atomic_int flag;
void *t1(void *a){ while (!atomic_load(&flag)) usleep(1000); return 0; }
void *t2(void *a){ while (!atomic_load(&flag)) sched_yield(); return 0; }
void *t3(void *a){ struct timespec ts = { 0, 1000 };
	while (!atomic_load(&flag)) nanosleep(&ts, 0); return 0; }
void *t4(void *a){ while (!atomic_load(&flag)) poll(0, 0, 1); return 0; }
int main(){ pthread_t p[4];
	for (int i = 0; i < 5; i++) usleep(10);	/* reads nothing: not a polling loop */
	pthread_create(&p[0], 0, t1, 0);
	pthread_create(&p[1], 0, t2, 0);
	pthread_create(&p[2], 0, t3, 0);
	pthread_create(&p[3], 0, t4, 0);
	atomic_store(&flag, 1);
	for (int i = 0; i < 4; i++) pthread_join(p[i], 0);
	return 0; }
