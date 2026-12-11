#include <pthread.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int x;
void *t(void *a){ pthread_mutex_lock(&m); x++; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b,c; pthread_create(&a,0,t,0); pthread_create(&b,0,t,0); pthread_create(&c,0,t,0); pthread_join(a,0); pthread_join(b,0); pthread_join(c,0); return 0; }
