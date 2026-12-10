#include <pthread.h>
#include <unistd.h>
#include <stdlib.h>
#include <stdatomic.h>
long N; atomic_int g;
void *t(void *a){ for (long i=0;i<N;i++) { usleep(1); } return 0; }
void *u(void *a){ for (long i=0;i<N;i++) { atomic_fetch_add_explicit(&g,1,memory_order_relaxed); } return 0; }
int main(int c, char **v){ N = atol(v[1]); pthread_t a; pthread_create(&a,0,(v[2][0]=='s')?t:u,0); pthread_join(a,0); return 0; }
