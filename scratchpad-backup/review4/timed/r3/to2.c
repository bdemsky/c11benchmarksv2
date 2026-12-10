// trywait + back-off sleep
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <unistd.h>
sem_t s;
void *t(void *a){ while (sem_trywait(&s) != 0) usleep(100); return 0; }
int main(){ pthread_t p; sem_init(&s,0,0); pthread_create(&p,0,t,0); sem_post(&s); pthread_join(p,0); return 0; }
