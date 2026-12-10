// EXPECT: -x1 => Total executions: 1
// TIMEOUT: 20
/* a store and a fetch-add per iteration: once quadratic (the initial
 * value's duplicate-edge scan grew with every write); 300000
 * iterations took over 60 s, now under a second */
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
int main(int c, char **v){ N = 300000; mode = 'm'; pthread_t a; pthread_create(&a,0,u,0); pthread_join(a,0); return 0; }
