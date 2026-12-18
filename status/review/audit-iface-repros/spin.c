#include <stdio.h>
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
atomic_int x;
void *t(void *a){ for(int i=0;i<200000;i++) atomic_fetch_add_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ pthread_t p[2]; for(int i=0;i<2;i++)pthread_create(&p[i],0,t,0); for(int i=0;i<2;i++)pthread_join(p[i],0); return 0;}
