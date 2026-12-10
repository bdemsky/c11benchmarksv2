// EXPECT: -g => Deadlock detected.*raise -T
// A sleep-polling loop on a flag nobody sets hangs: in -g it blocks after
// -T timeouts in a row and, since its reads see the latest writes, is
// reported as a deadlock (see sleep-poll-loop.c).
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
atomic_int flag, other;
void *t(void *a){ while (!atomic_load(&flag)) usleep(1000); return 0; }
int main(){ pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&other, 1);
	pthread_join(p, 0); return 0; }
