#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
int p[2]; atomic_int got;
void *Wr(void*a){ write(p[1],"abc",3); return 0; }
void *Rd(void*a){ char b[2]; int n; int tot=0; while ((n=read(p[0],b,2))>0) tot+=n; atomic_fetch_add(&got,tot); return 0; }
int main(){ pthread_t w1,w2,r1,r2; pipe(p);
  pthread_create(&r1,0,Rd,0);
#ifdef R2
 pthread_create(&r2,0,Rd,0);
#endif
  pthread_create(&w1,0,Wr,0); 
#ifdef W2
pthread_create(&w2,0,Wr,0);pthread_join(w2,0); 
#endif
  pthread_join(w1,0); close(p[1]);
  pthread_join(r1,0); 
#ifdef R2
pthread_join(r2,0);
#endif
 assert(atomic_load(&got)==3
#ifdef W2
+3
#endif
); return 0; }
