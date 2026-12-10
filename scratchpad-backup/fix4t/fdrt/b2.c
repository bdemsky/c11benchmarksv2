// same with pipe + select and 10ms timeout loop
#include <unistd.h>
#include <sys/select.h>
#include <pthread.h>
#include <stdio.h>
#include <assert.h>
int p[2]; int data;
void *W(void*a){ data = 42; write(p[1],"x",1); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  for(;;){ fd_set r; FD_ZERO(&r); FD_SET(p[0],&r); struct timeval tv={0,10000};
    int k=select(p[0]+1,&r,0,0,&tv); if (k>0) { assert(FD_ISSET(p[0],&r)); break; } }
  char c; int n=read(p[0],&c,1); assert(n==1); assert(data==42);
  pthread_join(t,0); return 0; }
