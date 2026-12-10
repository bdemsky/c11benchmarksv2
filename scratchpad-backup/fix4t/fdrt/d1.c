// real deadlock: thread reads an empty pipe nobody writes
#include <unistd.h>
#include <pthread.h>
int p[2];
void *Rd(void*a){ char b; read(p[0],&b,1); return 0; }
int main(){ pthread_t r1; pipe(p); pthread_create(&r1,0,Rd,0); pthread_join(r1,0); return 0; }
