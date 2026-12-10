#include <pthread.h>
#include <assert.h>
#include <stdatomic.h>
pthread_barrier_t b; atomic_int n; int serial;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t(void *a){ atomic_fetch_add(&n,1); int r = pthread_barrier_wait(&b); assert(atomic_load(&n)==3);
 if (r==PTHREAD_BARRIER_SERIAL_THREAD){ pthread_mutex_lock(&m); serial++; pthread_mutex_unlock(&m);} return 0; }
int main(){ pthread_t x[3]; pthread_barrier_init(&b,0,3);
 for(int i=0;i<3;i++) pthread_create(&x[i],0,t,0); for(int i=0;i<3;i++) pthread_join(x[i],0); assert(serial==1); return 0; }
