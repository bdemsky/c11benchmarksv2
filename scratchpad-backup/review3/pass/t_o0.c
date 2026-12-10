#include <pthread.h>
#include <stdatomic.h>
atomic_int flag;
static void *t(void *arg) { while (!atomic_load(&flag)) ; return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0); atomic_store(&flag, 1); pthread_join(p, 0); return 0; }
