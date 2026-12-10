// a helper that uses a semaphore to wait for a worker, called twice
#include <semaphore.h>
#include <pthread.h>
sem_t done;
void *w(void *a){ sem_post(&done); return 0; }
void run(void){ pthread_t t; sem_init(&done,0,0); pthread_create(&t,0,w,0); sem_wait(&done); pthread_join(t,0); sem_destroy(&done); }
int main(){ run(); run(); return 0; }
