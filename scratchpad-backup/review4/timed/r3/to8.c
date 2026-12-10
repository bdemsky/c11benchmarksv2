#include <pthread.h>
#include <unistd.h>
volatile int flag;
void *t(void *a){ while (!flag) usleep(10); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); flag = 1; pthread_join(p,0); return 0; }
