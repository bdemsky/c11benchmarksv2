// poller waits poll(-1) on {pipe read end, an unmodelled socket}: mixed set. Writer waits (W: 0 usleep, 1 cond_timedwait, 2 sem_timedwait), then writes the pipe.
#include <pthread.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
#include <time.h>
#include <semaphore.h>
#include <sys/socket.h>
#ifndef W
#define W 0
#endif
int p[2], sv[2];
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s;
void *wr(void *a) {
#if W == 0
	usleep(5000);
#elif W == 1
	struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts); ts.tv_nsec += 5000000; if (ts.tv_nsec >= 1000000000) { ts.tv_sec++; ts.tv_nsec -= 1000000000; }
	pthread_mutex_lock(&m); pthread_cond_timedwait(&c, &m, &ts); pthread_mutex_unlock(&m);
#else
	struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts); ts.tv_nsec += 5000000; if (ts.tv_nsec >= 1000000000) { ts.tv_sec++; ts.tv_nsec -= 1000000000; }
	sem_timedwait(&s, &ts);
#endif
	write(p[1], "x", 1);
	return 0;
}
int main() {
	pipe(p); socketpair(AF_UNIX, SOCK_STREAM, 0, sv); sem_init(&s, 0, 0);
	pthread_t t; pthread_create(&t, 0, wr, 0);
#ifdef ONLY
	struct pollfd pf[1] = { { p[0], POLLIN, 0 } };
	poll(pf, 1, -1);
#else
	struct pollfd pf[2] = { { p[0], POLLIN, 0 }, { sv[0], POLLIN, 0 } };
	poll(pf, 2, -1);
#endif
	char ch; read(p[0], &ch, 1);
	pthread_join(t, 0);
	printf("OUT ok %c\n", ch);
	return 0;
}
