#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *w(void *a){ atomic_fetch_add(&x, 1); return 0; }
int main(){ for (int i=0;i<70;i++){ pthread_t t; pthread_create(&t,0,w,0); pthread_join(t,0);} return 0; }
