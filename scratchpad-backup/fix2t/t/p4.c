// barrier 2 rounds; correct
#include <pthread.h>
#include <assert.h>
#include <stdatomic.h>
pthread_barrier_t b; atomic_int serial;
void *w(void *a){ for (int i=0;i<2;i++) if (pthread_barrier_wait(&b)==PTHREAD_BARRIER_SERIAL_THREAD) atomic_fetch_add(&serial,1); return 0; }
int main(){ pthread_t a,c; pthread_barrier_init(&b,0,2); pthread_create(&a,0,w,0); pthread_create(&c,0,w,0);
 pthread_join(a,0); pthread_join(c,0); assert(atomic_load(&serial)==2); return 0; }
