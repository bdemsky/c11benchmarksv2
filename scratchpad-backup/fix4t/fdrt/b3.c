// lost wakeup with pipes: reader checks flag, then blocks in read; writer drains... real deadlock:
// two threads each read before write
#include <unistd.h>
#include <pthread.h>
#include <assert.h>
int p[2], q[2];
void *A(void*a){ char c; read(p[0],&c,1); write(q[1],"x",1); return 0; }
int main(){ pthread_t t; pipe(p); pipe(q); pthread_create(&t,0,A,0);
  char c; read(q[0],&c,1); write(p[1],"x",1);
  pthread_join(t,0); return 0; }
