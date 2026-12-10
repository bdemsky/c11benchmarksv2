#define _GNU_SOURCE
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <sched.h>
pthread_t mainid;
void *t(void *a){ char b[32]="?"; pthread_setname_np(pthread_self(),"w"); int g=pthread_getname_np(pthread_self(),b,32);
  printf("self: %d %s\n", g, b);
  g = pthread_getname_np(mainid,b,32); printf("main from thread: %d %s kill=%d\n", g, b, pthread_kill(mainid,0));
  return 0; }
int main(){ char b[32]="?"; mainid = pthread_self();
  pthread_setname_np(mainid,"mainthr"); int g=pthread_getname_np(mainid,b,32); printf("main: %d %s\n", g, b);
  cpu_set_t cs; printf("aff=%d\n", pthread_getaffinity_np(mainid,sizeof cs,&cs));
  pthread_t a; pthread_create(&a,0,t,0); pthread_join(a,0); return 0; }
