#include <pthread.h>
#include <assert.h>
pthread_once_t o = PTHREAD_ONCE_INIT; int v;
void init(void){ v++; }
void *t(void *a){ pthread_once(&o,init); assert(v==1); return 0; }
int main(){ pthread_t x[3];
 for(int i=0;i<3;i++) pthread_create(&x[i],0,t,0); for(int i=0;i<3;i++) pthread_join(x[i],0); return 0; }
