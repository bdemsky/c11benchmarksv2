#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <stdatomic.h>
static double rt(void){ struct timespec t; syscall(228, CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec*1e-9; }
void *volatile sink;
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  double t0 = rt();
#if MODE==0
  for (int i=0;i<N;i++){ char *volatile p = malloc(SZ); p[0]=1; sink=p; free(p); }
#elif MODE==1
  { size_t n = 64ULL<<30; char *p = mmap(0,n,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE,-1,0);
    if (p==MAP_FAILED) { perror("mmap"); return 1; }
    for (size_t o=0;o<n;o+= n/TOUCH) { atomic_int *q = (atomic_int*)(p+o); atomic_store(q,1); }
    double t1 = rt(); munmap(p,n); fprintf(stderr,"munmap %.3f s\n", rt()-t1); }
#elif MODE==2
  for (int i=0;i<N;i++){ atomic_int *p = malloc(SZ); sink = p; p = sink; for (int j=0;j<SZ/4;j+=STEP) atomic_store(&p[j],j); free(p); }
#endif
  fprintf(stderr,"elapsed %.3f s\n", rt()-t0); return 0; }
