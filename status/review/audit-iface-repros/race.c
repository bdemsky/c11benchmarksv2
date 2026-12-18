#include <pthread.h>
#include <stdio.h>
int x;
void *t(void *a){ x=1; return 0;}
int main(){ pthread_t p; pthread_create(&p,0,t,0); int v=x; pthread_join(p,0); printf("v=%d\n",v); return 0;}
