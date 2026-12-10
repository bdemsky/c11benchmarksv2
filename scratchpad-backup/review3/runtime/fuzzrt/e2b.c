#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <assert.h>
extern char **environ;
void *thr(void *a){ return 0; }
int main(int argc, char **argv){
  if (argc > 1) { printf("child argc=%d last=%s env=%s\n", argc, argv[argc-1], getenv("E2")?getenv("E2"):"-"); return 0; }
  pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  printf("captured-before\n");
  int r = execl("/nonexistent/x", "x", "a", (char*)0); int e = errno;
  printf("captured-after-failed-exec r=%d errno=%d\n", r, e);
  r = execlp("nonexistent-prog-xyz", "x", (char*)0);
  printf("captured-after-failed-execlp r=%d\n", r);
#ifdef BUGOUT
  assert(0);
#endif
  char *env[] = { "E2=fromexecle", "C11TESTER=-x 1", getenv("LD_LIBRARY_PATH") ? (setenv("X","",1), strdup("LD_LIBRARY_PATH=/home/bdemsky/mc/benchmarks/wt-review3")) : "A=b", 0 };
#if MODE==0
  execle("/proc/self/exe", "e2", "1", "2", "3", "four", (char*)0, env);
#else
  execl("/proc/self/exe", "e2", "1", "2", "3", "4", "5", "6", "7", "eight", (char*)0);
#endif
  perror("exec"); return 1; }
