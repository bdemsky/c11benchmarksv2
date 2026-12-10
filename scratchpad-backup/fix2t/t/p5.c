// once; correct
#include <pthread.h>
#include <assert.h>
pthread_once_t o = PTHREAD_ONCE_INIT; int v;
void init(void){ v++; }
void *w(void *a){ pthread_once(&o, init); assert(v==1); return 0; }
int main(){ pthread_t a,c; pthread_create(&a,0,w,0); pthread_create(&c,0,w,0); pthread_once(&o, init);
 pthread_join(a,0); pthread_join(c,0); assert(v==1); return 0; }
