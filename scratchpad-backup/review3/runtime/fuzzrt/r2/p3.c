// malloc, fill (instrumented stores), free: cost of free() for touched buffers
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#ifndef SZ
#define SZ (1<<20)
#endif
atomic_int g;
long * volatile gp;
int main(){
  atomic_store(&g,1);
  for(int i=0;i<ITER;i++){
    long *p = malloc(SZ); gp = p; p = gp;
    for (size_t k = 0; k < SZ/sizeof(long); k++) p[k] = k + i;   // instrumented plain stores
#ifndef NOFREE
    free(p);
#endif
  }
  return 0; }
