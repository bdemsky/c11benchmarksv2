// Thread B waits for a flag, retrying with usleep(1) (libmodel's epoll_wait
// does the same). Main sleeps (usleep or nanosleep) before setting the flag.
// Natively prints "ok". Argument: 0 = main uses usleep(1000), 1 = nanosleep 1 ms,
// 2 = no sleep in main.
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
static atomic_int flag;
static void *waiter(void *p) {
	while (!atomic_load_explicit(&flag, memory_order_acquire))
		usleep(1);
	return NULL;
}
int main(int argc, char **argv) {
	int mode = argc > 1 ? atoi(argv[1]) : 0;
	pthread_t t; pthread_create(&t, NULL, waiter, NULL);
	if (mode == 0) usleep(1000);
	else if (mode == 1) { struct timespec ts = {0, 1000000}; nanosleep(&ts, NULL); }
	atomic_store_explicit(&flag, 1, memory_order_release);
	pthread_join(t, NULL);
	printf("ok\n");
	return 0;
}
