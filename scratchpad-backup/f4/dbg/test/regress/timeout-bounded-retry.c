// EXPECT: -g => Program has hit assertion.*line 30
// EXPECT: -g -T 1 => Deadlock detected.*raise -T
// EXPECT: -g -T 3 => Program has hit assertion.*line 30
// Retry loops that give up after a few timeouts (review round 2, finding
// 4).  In -g a timeout that repeated the previous one at the same place
// with no write in between always blocked, so a loop that gives up after
// its second timeout never got there; and the place was the waited-on
// object (or, for select, a stack slot), so two different calls in a row
// counted as a repeat.  Now a thread may time out -T times in a row
// (default 2) at one call site (its return address) before the next
// timeout blocks.
#include <pthread.h>
#include <semaphore.h>
#include <sys/select.h>
#include <time.h>
#include <assert.h>
sem_t s;
int main(){ struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts);
	sem_init(&s, 0, 0);
	/* two calls, not a loop: never a repeat, whatever -T */
	sem_timedwait(&s, &ts);
	sem_timedwait(&s, &ts);
	struct timeval tv = { 0, 1000 };
	select(0, 0, 0, 0, &tv);
	tv.tv_usec = 1000;
	select(0, 0, 0, 0, &tv);
	int tries = 0, gave_up = 0;
	while (sem_timedwait(&s, &ts) != 0)
		if (++tries == 2) { gave_up = 1; break; }
	assert(!gave_up);	/* nobody posts: fails once the retry gives up */
	return 0; }
