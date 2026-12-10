#include <pthread.h>
#include <assert.h>
pthread_mutex_t m; int x;
void *t(void *a){ pthread_mutex_lock(&m); x++; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b;
 for (int i=0;i<2;i++){ pthread_mutex_init(&m,0);
 pthread_create(&a,0,t,0); pthread_create(&b,0,t,0);
 pthread_join(a,0); pthread_join(b,0); pthread_mutex_destroy(&m);} assert(x==4); return 0; }
