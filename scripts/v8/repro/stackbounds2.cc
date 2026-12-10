// V8 (base::Stack::GetStackStart, Isolate stack limits) takes a thread's stack bounds from
// pthread_getattr_np(pthread_self()) and checks that the current stack pointer is inside them.
#include <pthread.h>
#include <cstdio>
#include <thread>
static void check(const char *who) {
  pthread_attr_t a; void *base; size_t size; int local;
  pthread_getattr_np(pthread_self(), &a);
  pthread_attr_getstack(&a, &base, &size);
  /* pthread_attr_destroy(&a): see stackbounds.cc (aborts under the model) */
  char *lo = (char *)base, *hi = lo + size, *sp = (char *)&local;
  printf("%s: stack [%p,%p) local %p -> %s\n", who, lo, hi, sp, (sp >= lo && sp < hi) ? "inside" : "OUTSIDE");
}
int main() {
  check("main before model");
  std::thread t([] { check("thread"); });
  check("main in model");
  t.join();
}
