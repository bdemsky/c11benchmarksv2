// escaped pipe (dprintf): a reader thread waits while the writer thread sleeps first
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
int p[2];
void *w(void *a) {
#ifdef SLEEP
	usleep(SLEEP);
#endif
	dprintf(p[1], "x");
	return 0;
}
int main() {
	pthread_t t;
	pipe(p);
#ifdef PRE
	dprintf(p[1], "y");
	char d; read(p[0], &d, 1);
#endif
	pthread_create(&t, 0, w, 0);
	char c = 0;
	assert(read(p[0], &c, 1) == 1);
	assert(c == 'x');
	pthread_join(t, 0);
#ifdef DEAD
	read(p[0], &c, 1);   // nothing will ever come: a deadlock
#endif
	printf("OUT ok\n");
	return 0;
}
