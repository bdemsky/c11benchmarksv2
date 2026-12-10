#include <pthread.h>
#include <unistd.h>
#include <stdatomic.h>
atomic_int a;
static void *T(void *x){ for(;;){ (void)atomic_load(&a); usleep(1);} }
int main(){ pthread_t t; pthread_create(&t,0,T,0); pthread_join(t,0); return 0; }
