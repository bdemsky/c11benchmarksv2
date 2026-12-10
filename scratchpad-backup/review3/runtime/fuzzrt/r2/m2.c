// -m -r: stores and RMWs mixed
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
