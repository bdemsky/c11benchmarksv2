/* -m -r with stores and RMWs: collectActions marks an RMW ready to free
 * (READY_FREE), which made r_modification_order take it for a read and
 * use its reads_from, already deleted: a new graph node for the deleted
 * write, then a crash in ModelAction::is_free. */
// EXPECT: -x 300 -m 5 -f 3 -r => Number of buggy executions: 0
// EXPECT: -x 300 -m 1 -f 1 -r => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
void *s(void *a){ for (int i = 0; i < 20; i++) atomic_store_explicit(&x, i, memory_order_relaxed); return 0; }
void *r(void *a){ for (int i = 0; i < 20; i++) atomic_fetch_add_explicit(&x, 100, memory_order_relaxed); return 0; }
int main(){ pthread_t a, b, c;
  pthread_create(&a, 0, s, 0); pthread_create(&b, 0, r, 0); pthread_create(&c, 0, r, 0);
  pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0);
  return 0; }
