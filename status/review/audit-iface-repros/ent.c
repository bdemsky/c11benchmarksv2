#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <sys/random.h>
#include <time.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ unsigned long r=0; getrandom(&r,sizeof r,0); FILE*f=fopen("/dev/urandom","r"); unsigned long q=0; fread(&q,8,1,f); fclose(f);
 struct timespec ts; clock_gettime(CLOCK_MONOTONIC,&ts);
 pthread_t p; pthread_create(&p,0,t,0); atomic_store_explicit(&x,(int)(r&0xff),memory_order_relaxed); pthread_join(p,0); printf("r=%lx q=%lx t=%ld.%09ld\n",r,q,(long)ts.tv_sec,ts.tv_nsec); return 0;}
