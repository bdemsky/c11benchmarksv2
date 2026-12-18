#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
void *t(void *a){ for(int i=1;i<=14;i++) atomic_store_explicit(&x,i,memory_order_relaxed); return 0;}
int main(){ pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0);
 switch(v){
  case 1: assert(v==-1); break;
  case 2: assert(v==-2); break;
  case 3: assert(v==-3); break;
  case 4: assert(v==-4); break;
  case 5: assert(v==-5); break;
  case 6: assert(v==-6); break;
  case 7: assert(v==-7); break;
  case 8: assert(v==-8); break;
  case 9: assert(v==-9); break;
  case 10: assert(v==-10); break;
  case 11: assert(v==-11); break;
  case 12: assert(v==-12); break;
  case 13: assert(v==-13); break;
  case 14: assert(v==-14); break;
 } return 0; }
