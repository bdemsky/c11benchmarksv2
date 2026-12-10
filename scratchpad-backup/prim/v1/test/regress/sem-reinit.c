// EXPECT: -g => TruSt: complete executions: 1
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x20 => Number of buggy executions: 0
// A second sem_init on a used semaphore was a plain store in -g, so the
// semaphore's earlier atomic writes were the only values a later wait could
// read: trywait after the re-init failed, and run() lost its executions
// (0 complete before the fix).
#include <semaphore.h>
#include <pthread.h>
#include <assert.h>
sem_t s, done;
void *w(void *a) { sem_post(&done); return 0; }
void run(void) {
	pthread_t t;
	sem_init(&done, 0, 0);
	pthread_create(&t, 0, w, 0);
	sem_wait(&done);
	pthread_join(t, 0);
	sem_destroy(&done);
}
int main() {
	sem_init(&s, 0, 1); sem_wait(&s); sem_destroy(&s);
	sem_init(&s, 0, 1); assert(sem_trywait(&s) == 0);
	run();
	run();
	return 0;
}
