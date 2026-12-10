// pthread_kill(t,0) / getname on a finished, then joined thread; names
#define _GNU_SOURCE
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <sched.h>
void *t(void *a){ return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
  pthread_setname_np(a,"worker");
  for (int i=0;i<5;i++) sched_yield();
  int r = pthread_kill(a,0); char buf[32]="?"; int g = pthread_getname_np(a,buf,sizeof buf);
  printf("kill=%d getname=%d %s\n", r, g, buf);
  pthread_join(a,0);
  return 0; }
