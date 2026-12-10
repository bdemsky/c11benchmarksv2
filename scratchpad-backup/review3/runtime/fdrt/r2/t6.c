// poll with timeout N times on a pipe nobody writes
#include <poll.h>
#include <unistd.h>
#include <pthread.h>
#include <assert.h>
int p[2];
void *t(void*a){return 0;}
int main(){ pthread_t a; pthread_create(&a,0,t,0); pipe(p); struct pollfd pf={p[0],POLLIN,0};
  int n=0; for (int i=0;i<3;i++) if (poll(&pf,1,5)==0) n++;
  assert(n==3); pthread_join(a,0); return 0; }
