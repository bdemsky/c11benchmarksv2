#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
static atomic_int x;
static void *t(void *a) { atomic_store(&x, 1); return 0; }
int main(void) {
	pthread_t th; pthread_create(&th, 0, t, 0); pthread_join(th, 0);
	char buf[64]; int n = 0;
	while (fgets(buf, sizeof buf, stdin)) n++;
	if (n != 3) { fprintf(stderr, "lines read: %d\n", n); __builtin_trap(); }
	return 0;
}
