#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
atomic_int flag;
void *t(void *a){ while (!atomic_load(&flag)) usleep(1000); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); atomic_store(&flag, 1); pthread_join(p,0); return 0; }
