// idle worker blocked in read()/poll() of its wake pipe when main returns
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
int p[2];
void *Rd(void*a){ 
#ifdef POLL
 struct pollfd pf={p[0],POLLIN,0}; poll(&pf,1,-1);
#endif
 char b; read(p[0],&b,1); return 0; }
int main(){ pthread_t r1; pipe(p); pthread_create(&r1,0,Rd,0); pthread_detach(r1); return 0; }
