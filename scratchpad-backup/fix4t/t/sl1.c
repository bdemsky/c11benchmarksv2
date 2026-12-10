#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *t(void *a){ atomic_store(&x, 1); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); for (int i = 0; i < N; i++) usleep(1000); pthread_join(p,0); return atomic_load(&x) - 1; }
