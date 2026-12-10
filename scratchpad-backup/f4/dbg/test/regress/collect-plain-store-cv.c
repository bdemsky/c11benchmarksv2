/* Race-free: every access to x is under the mutex, some stores plain,
 * some atomic.  With -m, collectActions could remove the action at which
 * a plain store was recorded, and convertNonAtomicStore then gave the
 * store an older action's clock vector, without the lock acquire: the
 * locked load could read an older store (false assertion, about 1 run of
 * 2).  Now the store gets its thread's current vector. */
// EXPECT: -x 200 -m 1 -f 1 => Number of buggy executions: 0
// EXPECT: -x 200 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
atomic_int x;
int last;      /* protected by m */
atomic_int pad;
void *w(void *a){
  long id = (long)a;
  for (int i = 0; i < 6; i++) {
    pthread_mutex_lock(&m);
    int v = id * 100 + i;
    if ((i + id) & 1) *(int *)&x = v; else atomic_store_explicit(&x, v, memory_order_relaxed);
    last = v;
    pthread_mutex_unlock(&m);
    atomic_fetch_add_explicit(&pad, 1, memory_order_relaxed);
  }
  return 0; }
void *r(void *a){
  for (int i = 0; i < 6; i++) {
    pthread_mutex_lock(&m);
    int v = atomic_load_explicit(&x, memory_order_relaxed);
    assert(v == last);
    pthread_mutex_unlock(&m);
    atomic_fetch_add_explicit(&pad, 1, memory_order_relaxed);
  }
  return 0; }
int main(){ pthread_t a, b, c;
  pthread_create(&a, 0, w, (void *)1); pthread_create(&b, 0, w, (void *)2); pthread_create(&c, 0, r, 0);
  pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0);
  return 0; }
