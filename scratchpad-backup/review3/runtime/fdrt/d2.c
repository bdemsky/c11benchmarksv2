// real deadlock: poll forever on an eventfd nobody writes
#include <unistd.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <pthread.h>
int e;
void *Rd(void*a){ struct pollfd pf={e,POLLIN,0}; poll(&pf,1,-1); return 0; }
int main(){ pthread_t r1; e=eventfd(0,0); pthread_create(&r1,0,Rd,0); pthread_join(r1,0); return 0; }
