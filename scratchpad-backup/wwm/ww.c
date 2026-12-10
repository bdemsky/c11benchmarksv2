#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
int a, b, c;
void *thread_1(void *u) { a = atomic_load_explicit(&x, memory_order_acquire); b = atomic_load_explicit(&y, memory_order_seq_cst); return NULL; }
void *thread_2(void *u) { atomic_store_explicit(&x, 1, memory_order_seq_cst); atomic_store_explicit(&x, 2, memory_order_seq_cst); return NULL; }
void *thread_3(void *u) { atomic_store_explicit(&y, 1, memory_order_seq_cst); c = atomic_load_explicit(&x, memory_order_seq_cst); return NULL; }
int main() {
	pthread_t t1, t2, t3;
	pthread_create(&t1, NULL, thread_1, NULL); pthread_create(&t2, NULL, thread_2, NULL); pthread_create(&t3, NULL, thread_3, NULL);
	pthread_join(t1, 0); pthread_join(t2, 0); pthread_join(t3, 0);
	printf("OUT a=%d b=%d c=%d\n", a, b, c);
	return 0;
}
