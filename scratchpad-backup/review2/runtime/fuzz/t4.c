// free() cost for medium blocks
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#ifndef SZ
#define SZ 60000
#endif
atomic_int g; char * volatile gp;
int main(){
  atomic_store(&g,1);
  for(int i=0;i<ITER;i++){ char *p = malloc(SZ); gp = p; p = gp; p[0]=1; p[SZ-1]=2; atomic_fetch_add(&g,1); free(p); }
  return 0; }
