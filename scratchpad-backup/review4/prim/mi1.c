// two threads re-init the same global mutex, each under a global lock G
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_mutex_t G = PTHREAD_MUTEX_INITIALIZER;
pthread_mutex_t m;
int data;
void *t(void *a) {
	pthread_mutex_lock(&G);
	pthread_mutex_init(&m, NULL);
	pthread_mutex_lock(&m);
	data++;
	pthread_mutex_unlock(&m);
	pthread_mutex_destroy(&m);
	pthread_mutex_unlock(&G);
	return 0;
}
int main() {
	pthread_t a, b;
	pthread_create(&a, 0, t, 0);
	pthread_create(&b, 0, t, 0);
	pthread_join(a, 0);
	pthread_join(b, 0);
	assert(data == 2);
	return 0;
}
