// EXPECT: -x5 => Number of buggy executions: 0
// EXPECT: -x5 => Number of complete, bug-free executions: 5
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: 1
// pthread_setname_np/getname_np/kill on a thread that has not run yet
// crashed: Thread::thread was uninitialised until the thread's first run,
// and pthread_create stored only the low 32 bits of the pthread_t, so the
// wrappers took the handle for a real thread.  Names set on the real
// threads also landed on the wrong thread (getname of main from another
// thread returned the other thread's name); the model now keeps them.
#define _GNU_SOURCE
#include <pthread.h>
#include <signal.h>
#include <string.h>
#include <assert.h>
pthread_t mainid;
void *t(void *a) {
	char b[32] = "?";
	assert(pthread_setname_np(pthread_self(), "w") == 0);
	assert(pthread_getname_np(pthread_self(), b, 32) == 0 && !strcmp(b, "w"));
	assert(pthread_getname_np(mainid, b, 32) == 0 && !strcmp(b, "mainthr"));
	assert(pthread_kill(mainid, 0) == 0);
	return 0;
}
void *u(void *a) { return 0; }
int main() {
	char b[32] = "?";
	pthread_t a, c;
	mainid = pthread_self();
	assert(pthread_setname_np(mainid, "mainthr") == 0);
	assert(pthread_setname_np(mainid, "a name that is too long") != 0);
	/* not started yet */
	pthread_create(&c, 0, u, 0);
	assert(pthread_setname_np(c, "worker") == 0);
	assert(pthread_kill(c, 0) == 0);
	assert(pthread_getname_np(c, b, sizeof b) == 0 && !strcmp(b, "worker"));
	pthread_create(&a, 0, t, 0);
	pthread_join(a, 0);
	pthread_join(c, 0);
	assert(pthread_getname_np(mainid, b, sizeof b) == 0 && !strcmp(b, "mainthr"));
	return 0;
}
