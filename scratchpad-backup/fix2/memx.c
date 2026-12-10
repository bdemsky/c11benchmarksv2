#include <stdatomic.h>
#include <stdlib.h>
atomic_int g;
int main(int c, char **v){ long n = atol(v[1]); for (long i=0;i<n;i++) { atomic_store_explicit(&g,(int)i,memory_order_relaxed); (void)atomic_load_explicit(&g,memory_order_relaxed);} return 0; }
