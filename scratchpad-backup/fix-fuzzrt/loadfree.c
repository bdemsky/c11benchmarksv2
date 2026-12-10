#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int g;
void *t(void *a){ for(int i=0;i<300;i++){ atomic_int *p = malloc(sizeof(atomic_int)); *(int*)p = i; (void)atomic_load(p); free(p); atomic_fetch_add(&g,1);} return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t,0); pthread_join(a,0); pthread_join(b,0); return 0; }
