/* Minimal repro (C11Tester tool bug): a pthread-key destructor that defers
 * itself to the last destructor round (like libunwind's trace_cache_free,
 * which blink pulls in via -lunwind) and then calls an intercepted function
 * (pthread_mutex_lock).  C11Tester's own tlsdestructor has already finished
 * the model thread in that round, so the dying real thread re-enters the
 * scheduler concurrently with the joiner (double Thread::freeResources ->
 * mspace_free abort, or a crash in get_parent_action). */
#include <limits.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
static pthread_key_t key;
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static atomic_int x;
static _Thread_local int rounds;
static void dtor(void *v) {
  if (++rounds < PTHREAD_DESTRUCTOR_ITERATIONS) { pthread_setspecific(key, v); return; }
  pthread_mutex_lock(&mu);
  pthread_mutex_unlock(&mu);
}
static pthread_once_t once = PTHREAD_ONCE_INIT;
static void mk(void) { pthread_key_create(&key, dtor); }
static void *f(void *a) {
  pthread_once(&once, mk);          /* key created after C11Tester's own key */
  pthread_setspecific(key, (void *)1);
  atomic_fetch_add(&x, 1);
  return 0;
}
int main(void) {
  pthread_t t[2];
  for (int i = 0; i < 2; i++) pthread_create(&t[i], 0, f, 0);
  for (int i = 0; i < 20; i++) atomic_load(&x);
  for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
  printf("x=%d\n", atomic_load(&x));
  return 0;
}
