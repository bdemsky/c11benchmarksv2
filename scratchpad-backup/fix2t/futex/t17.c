// sleep idiom twice
#include <poll.h>
#include <sys/select.h>
#include <pthread.h>
void *t(void*a){return 0;}
int main(){ pthread_t a; pthread_create(&a,0,t,0);
  for (int i=0;i<2;i++) poll(0,0,1);
  pthread_join(a,0); return 0; }
