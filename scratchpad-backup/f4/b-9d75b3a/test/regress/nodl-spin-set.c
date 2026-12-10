// EXPECT: -g => TruSt: buggy executions: 0
/* spin until another thread sets the flag */
#include <pthread.h>
#include <stdatomic.h>
static atomic_int flag;
static void *t(void *x) { while (!atomic_load_explicit(&flag, memory_order_acquire)) ; return 0; }
int main(void) { pthread_t x; pthread_create(&x, 0, t, 0); atomic_store_explicit(&flag, 1, memory_order_release); pthread_join(x, 0); return 0; }
