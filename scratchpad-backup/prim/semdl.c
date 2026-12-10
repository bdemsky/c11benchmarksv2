#include <semaphore.h>
#include <pthread.h>
sem_t s;
void *t(void *a){ sem_wait(&s); return 0; }
int main(){ sem_init(&s,0,0); pthread_t a; pthread_create(&a,0,t,0); pthread_join(a,0); return 0; }
