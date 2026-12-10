// EXPECT: -x100 => Number of buggy executions: 0
// EXPECT: -x100 => Total executions: 100
// Fuzzing mode: timed waits expired before their deadline and sleeps took
// no time (from RocksDB / gRPC / Mooncake bring-up): with every thread
// blocked, the scheduler woke a random sleeper, so a 30 s wait timed out
// before a 50 ms one, a 20 ms back-off returned after less than 20 ms of
// the program's clock, and a sleep-polling loop with a time budget ran
// out early.  Time is now virtual in fuzzing mode: a timed wait times out
// only once the clock reaches its deadline, sleeps advance it, and with
// every thread blocked it jumps to the earliest deadline.
#include <cerrno>
#include <cstdlib>
#include <ctime>
#include <atomic>
#include <pthread.h>
#include <unistd.h>
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER, mu2 = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cv = PTHREAD_COND_INITIALIZER, cv2 = PTHREAD_COND_INITIALIZER;
static bool done = false;
static std::atomic<bool> flag(false);
static timespec in_ms(long ms) {
	timespec t; clock_gettime(CLOCK_REALTIME, &t);
	t.tv_sec += ms / 1000; t.tv_nsec += (ms % 1000) * 1000000;
	if (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; }
	return t;
}
static long ms_since(const timespec &a) {
	timespec b; clock_gettime(CLOCK_REALTIME, &b);
	return (b.tv_sec - a.tv_sec) * 1000 + (b.tv_nsec - a.tv_nsec) / 1000000;
}
static void *idle(void *) { return nullptr; }
/* timedwait2: waits 50 ms on its own condvar, then signals main */
static void *signaller(void *) {
	timespec d = in_ms(50);
	pthread_mutex_lock(&mu2);
	while (pthread_cond_timedwait(&cv2, &mu2, &d) != ETIMEDOUT) {}
	pthread_mutex_unlock(&mu2);
	pthread_mutex_lock(&mu); done = true; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
	return nullptr;
}
static void *late_setter(void *) { usleep(50000); flag.store(true); return nullptr; }
int main() {
	/* timedwait3: an unsignalled 20 ms back-off lasts 20 ms */
	pthread_t t; pthread_create(&t, nullptr, idle, nullptr);
	timespec start; clock_gettime(CLOCK_REALTIME, &start);
	timespec dl = in_ms(20);
	pthread_mutex_lock(&mu);
	while (pthread_cond_timedwait(&cv, &mu, &dl) == 0) {}
	pthread_mutex_unlock(&mu);
	if (ms_since(start) < 20) abort();
	pthread_join(t, nullptr);
	/* timedwait2: the 30 s wait never times out before the 50 ms one */
	pthread_create(&t, nullptr, signaller, nullptr);
	dl = in_ms(30000);
	pthread_mutex_lock(&mu);
	while (!done) if (pthread_cond_timedwait(&cv, &mu, &dl) == ETIMEDOUT) abort();
	pthread_mutex_unlock(&mu);
	pthread_join(t, nullptr);
	/* a sleep lasts as long as asked */
	clock_gettime(CLOCK_REALTIME, &start);
	usleep(20000);
	if (ms_since(start) < 20) abort();
	/* sleep polling with a 1 s budget for a flag set after 50 ms */
	pthread_create(&t, nullptr, late_setter, nullptr);
	clock_gettime(CLOCK_REALTIME, &start);
	while (!flag.load() && ms_since(start) < 1000) usleep(1000);
	if (!flag.load()) abort();
	pthread_join(t, nullptr);
	return 0;
}
