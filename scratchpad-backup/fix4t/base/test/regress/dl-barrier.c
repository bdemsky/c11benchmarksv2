// EXPECT: -g => Deadlock detected
/* a barrier of 3 that only 2 threads reach */
#include <pthread.h>
pthread_barrier_t b;
void *t(void *a){ pthread_barrier_wait(&b); return 0; }
int main(){ pthread_t x[2]; pthread_barrier_init(&b,0,3);
 for(int i=0;i<2;i++) pthread_create(&x[i],0,t,0); for(int i=0;i<2;i++) pthread_join(x[i],0); return 0; }
