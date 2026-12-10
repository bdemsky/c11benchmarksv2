#include <pthread.h>
#include <unistd.h>
#include <stdlib.h>
long N;
void *nop(void *a){ return 0; }
void *t(void *a){ for (long i=0;i<N;i++) usleep(1); return 0; }
int main(int c, char **v){ N = atol(v[1]); int k = atoi(v[2]); pthread_t a[64];
  for (int i=0;i<k;i++) { pthread_create(&a[i],0,nop,0); }
  for (int i=0;i<k;i++) pthread_join(a[i],0);
  pthread_t x,y; pthread_create(&x,0,t,0); pthread_create(&y,0,t,0); pthread_join(x,0); pthread_join(y,0); return 0; }
