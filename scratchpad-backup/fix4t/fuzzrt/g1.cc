// function-local statics raced by several threads, slow init, throwing init, nested statics
#include <pthread.h>
#include <cstdio>
#include <cstdlib>
#include <atomic>
#include <unistd.h>
#include <stdexcept>
#include <mutex>
#include <sys/syscall.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
std::atomic<int> ninit{0}, nthrow{0};
struct Slow { int v; int arr[8]; Slow() { ninit++; usleep(1000); sched_yield(); v = 42; for (int i=0;i<8;i++) arr[i]=i; } };
struct Inner { int z; Inner() { z = 7; } };
static Inner &inner() { static Inner i; return i; }
struct Outer { int y; Outer() { y = inner().z + 1; } };
static Slow &get() { static Slow s; return s; }
static Outer &outer() { static Outer o; return o; }
static int thrower() { static int tries = 0;  // protected by the guard
  struct T { int v; T() { if (nthrow.fetch_add(1) == 0) throw std::runtime_error("x"); v = 5; } };
  static T t; return t.v; }
pid_t tids[8];
void *thr(void *a){ long id=(long)a; Slow &s = get(); if (s.v != 42 || s.arr[7] != 7) BUG("static not initialised\n");
  if (outer().y != 8) BUG("outer\n");
  int v; try { v = thrower(); } catch (...) { v = thrower(); }
  if (v != 5) BUG("thrower %d\n", v);
  tids[id] = gettid(); if (tids[id] != syscall(SYS_gettid)) BUG("gettid mismatch\n");
  return 0; }
int main(){ pthread_t t[4]; for (long i=0;i<4;i++) pthread_create(&t[i],0,thr,(void*)i);
  for (int i=0;i<4;i++) pthread_join(t[i],0);
  if (ninit != 1) BUG("init ran %d times\n", ninit.load());
  for (int i=0;i<4;i++) for (int j=i+1;j<4;j++) if (tids[i]==tids[j]) BUG("same tid\n");
  if (gettid() != getpid()) BUG("main tid %d pid %d\n", gettid(), getpid());
  for (int i=0;i<4;i++) if (tids[i]==gettid()) BUG("tid equals main\n");
  return 0; }
