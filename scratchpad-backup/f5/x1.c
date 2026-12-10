// NW wakers each add 1 to the futex word and wake; NR waiters wait (timed if TIMED) until word >= NW.
#include <pthread.h>
#include <stdatomic.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <time.h>
#include <limits.h>
#include <assert.h>
#ifndef NW
#define NW 2
#endif
#ifndef NR
#define NR 2
#endif
atomic_uint f;
void *waker(void *a) {
	atomic_fetch_add(&f, 1);
#ifndef BUG
	syscall(SYS_futex, &f, FUTEX_WAKE, INT_MAX, 0, 0, 0);
#else
	if ((long)a == 0) syscall(SYS_futex, &f, FUTEX_WAKE, INT_MAX, 0, 0, 0);
#endif
	return 0;
}
void *waiter(void *a) {
	unsigned v;
	while ((v = atomic_load(&f)) < NW) {
#ifdef TIMED
		struct timespec ts = { 1, 0 };
		syscall(SYS_futex, &f, FUTEX_WAIT, v, &ts, 0, 0);
#else
		syscall(SYS_futex, &f, FUTEX_WAIT, v, 0, 0, 0);
#endif
	}
	return 0;
}
int main() {
	pthread_t r[NR], w[NW];
	for (long i = 0; i < NR; i++) pthread_create(&r[i], 0, waiter, 0);
	for (long i = 0; i < NW; i++) pthread_create(&w[i], 0, waker, (void*)i);
	for (long i = 0; i < NR; i++) pthread_join(r[i], 0);
	for (long i = 0; i < NW; i++) pthread_join(w[i], 0);
	return 0;
}
