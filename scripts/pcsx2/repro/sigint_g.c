/* -g interrupted by timeout: no summary. Many executions: 3 threads x 6 relaxed stores/loads. */
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x;
static void *t(void *a) { for (int i = 0; i < 6; i++) { atomic_store_explicit(&x, i, memory_order_relaxed); (void)atomic_load_explicit(&x, memory_order_relaxed); } return 0; }
int main(void) { pthread_t a[3]; for (int i = 0; i < 3; i++) pthread_create(&a[i], 0, t, 0); for (int i = 0; i < 3; i++) pthread_join(a[i], 0); return 0; }
