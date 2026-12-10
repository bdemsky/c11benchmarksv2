#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
long N; atomic_int g; char mode;
void *u(void *a){ for (long i=0;i<N;i++) { switch(mode){
  case 'w': atomic_store_explicit(&g,i,memory_order_relaxed); break;
  case 'r': (void)atomic_load_explicit(&g,memory_order_relaxed); break;
  case 'a': atomic_fetch_add_explicit(&g,1,memory_order_relaxed); break;
  case 'x': atomic_fetch_add_explicit(&g,1,memory_order_acq_rel); break;
  case 'm': atomic_store_explicit(&g,i,memory_order_relaxed); atomic_fetch_add_explicit(&g,1,memory_order_relaxed); break; } } return 0; }
int main(int c, char **v){ N = atol(v[1]); mode=v[2][0]; pthread_t a; pthread_create(&a,0,u,0); pthread_join(a,0); return 0; }
