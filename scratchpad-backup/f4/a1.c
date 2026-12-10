// classic fork+pipe: child writes, parent reads until EOF
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#include <sys/wait.h>
int main(){ int p[2]; pipe(p); pid_t c = fork();
  if (c==0){ close(p[0]); write(p[1],"hello",5); _exit(0); }
  close(p[1]); char b[8]; int n = read(p[0],b,8); printf("rc=%d\n",n); assert(n==5);
  waitpid(c,0,0); return 0; }
