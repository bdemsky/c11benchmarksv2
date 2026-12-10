#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <sched.h>
#include <errno.h>
#include <semaphore.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
sem_t go, done;
void *thr(void *a){ char b[32]; if (pthread_getname_np(pthread_self(), b, sizeof b)) BUG("getname self\n");
  if (a && strcmp(b, (char*)a)) BUG("thread sees name '%s' want '%s'\n", b, (char*)a);
  pthread_setname_np(pthread_self(), "selfnamed"); sem_post(&done); sem_wait(&go); return 0; }
int main(){ pthread_t t, u; char b[32]; sem_init(&go,0,0); sem_init(&done,0,0);
  pthread_create(&t,0,thr,"early");
  // name a thread that has not started yet
  if (pthread_setname_np(t, "early")) BUG("setname not started\n");
  if (pthread_getname_np(t, b, sizeof b) || strcmp(b,"early")) BUG("getname not started '%s'\n", b);
  sem_wait(&done);
  if (pthread_getname_np(t, b, sizeof b) || strcmp(b,"selfnamed")) BUG("getname running '%s'\n", b);
  if (pthread_setname_np(t, "0123456789abcdef") != ERANGE) BUG("long name accepted\n");
  if (pthread_getname_np(t, b, 4) != ERANGE) BUG("short buffer\n");
  cpu_set_t cs; CPU_ZERO(&cs); if (pthread_getaffinity_np(t, sizeof cs, &cs)) BUG("getaffinity\n");
  if (pthread_setaffinity_np(t, sizeof cs, &cs)) BUG("setaffinity\n");
  if (pthread_kill(t, 0)) BUG("kill 0 live\n");
  int pol; struct sched_param sp; if (pthread_getschedparam(t,&pol,&sp)) BUG("getschedparam\n");
  sem_post(&go); pthread_join(t,0);
  // finished + joined thread
  int r = pthread_getname_np(t, b, sizeof b); if (r) fprintf(stderr,"note getname finished rc=%d\n", r);
  r = pthread_kill(t, 0);  if (r) fprintf(stderr,"note kill finished rc=%d\n", r);
  // main
  if (pthread_setname_np(pthread_self(), "mainname")) BUG("setname main\n");
  if (pthread_getname_np(pthread_self(), b, sizeof b) || strcmp(b,"mainname")) BUG("getname main '%s'\n", b);
  pthread_create(&u,0,thr,"mainname"); sem_wait(&done); sem_post(&go); pthread_join(u,0);  // inherits creator's name
  // invalid handle
  return 0; }
