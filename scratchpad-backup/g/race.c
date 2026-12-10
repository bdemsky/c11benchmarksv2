#include <pthread.h>
#include <stdatomic.h>
int data; atomic_int flag;
void *w(void *a) { data = 1; atomic_store_explicit(&flag, 1, MO); return 0; }
void *r(void *a) { if (atomic_load_explicit(&flag, memory_order_acquire)) return (void*)(long)data; return 0; }
int main() { pthread_t a, b; pthread_create(&a,0,w,0); pthread_create(&b,0,r,0); pthread_join(a,0); pthread_join(b,0); return 0; }
