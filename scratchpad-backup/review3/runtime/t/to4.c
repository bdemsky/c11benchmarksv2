// bounded observation loop: correct program
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <stdio.h>
atomic_int cnt;
void *t(void *a){ for (int i = 0; i < 3; i++) atomic_fetch_add(&cnt,1); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0);
 for (int i = 0; i < 5; i++) { usleep(1000); dprintf(2,"cnt %d\n", atomic_load(&cnt)); }
 pthread_join(p,0); return 0; }
