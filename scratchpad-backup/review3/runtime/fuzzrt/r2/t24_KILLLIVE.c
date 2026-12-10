#define _GNU_SOURCE
#define KILLLIVE
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <sched.h>
#include <stdatomic.h>
atomic_int go;
void *t(void *a){ 
#ifdef KILLLIVE
  while(!atomic_load(&go)) sched_yield();
#endif
  return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
#ifdef SETNAME
  pthread_setname_np(a,"worker");
#endif
  for (int i=0;i<5;i++) sched_yield();
#ifdef KILLLIVE
  printf("kill=%d\n", pthread_kill(a,0)); atomic_store(&go,1);
#endif
#ifdef KILL
  printf("kill=%d\n", pthread_kill(a,0));
#endif
#ifdef GETNAME
  char buf[32]="?"; int g = pthread_getname_np(a,buf,sizeof buf); printf("getname=%d %s\n", g, buf);
#endif
  pthread_join(a,0);
  return 0; }
