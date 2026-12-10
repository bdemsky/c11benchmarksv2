#include <pthread.h>
#include <unistd.h>
#include <assert.h>
#include <stdio.h>
int p[2]; int data;
void *T(void *a){ data = 42; write(p[1],"x",1); close(p[1]); return 0; }
int main(){ pthread_t a; pipe(p); pthread_create(&a,0,T,0);
  char c; int n = read(p[0],&c,1); assert(n==1 && c=='x'); assert(data==42);
  n = read(p[0],&c,1); assert(n==0);   /* EOF */
  pthread_join(a,0); return 0; }
