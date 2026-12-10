// fork+pipe: child writes and exits; parent keeps its write end open and reads 5 bytes
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#include <sys/wait.h>
int main(){ int p[2]; pipe(p); pid_t c = fork();
  if (c==0){ write(p[1],"hello",5); _exit(0); }
  char b[8]; int n = read(p[0],b,5); assert(n==5);
  waitpid(c,0,0); return 0; }
