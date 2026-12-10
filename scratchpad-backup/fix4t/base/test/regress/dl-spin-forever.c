// EXPECT: -g => Deadlock detected
/* spinning on a flag that only a never-taken branch sets */
#include <pthread.h>
#include <stdatomic.h>
static atomic_int flag, other;
static void *t(void *x) { while (!atomic_load_explicit(&flag, memory_order_acquire)) ; return 0; }
int main(int argc, char **argv) { pthread_t x; pthread_create(&x, 0, t, 0); atomic_store(&other, 1); if (argc > 5) atomic_store(&flag, 1); pthread_join(x, 0); return 0; }
