#include <pthread.h>
#include <signal.h>
void *f(void*p){return 0;}
int main(){pthread_t t; pthread_create(&t,0,f,0); pthread_join(t,0); raise(SIGUSR1); return 0;}
