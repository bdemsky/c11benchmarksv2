// popen-by-hand: fork, child redirects stdout to a pipe and execs; parent reads the pipe
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  int p[2]; pipe(p); pid_t c = fork();
  if (c == 0) { dup2(p[1], 1); close(p[0]); close(p[1]);
#ifdef EXECL
    execl("/bin/echo", "echo", "hello-from-child", (char*)0);
#else
    char *av[] = {"echo","hello-from-child",0}; execv("/bin/echo", av);
#endif
    _exit(127); }
  close(p[1]); char buf[100]; ssize_t n = read(p[0], buf, 99); if (n < 0) n = 0; buf[n]=0; waitpid(c,0,0);
  if (strcmp(buf,"hello-from-child\n")) { fprintf(stderr,"BUG parent read '%s' from the child's pipe\n", buf); abort(); }
  return 0; }
