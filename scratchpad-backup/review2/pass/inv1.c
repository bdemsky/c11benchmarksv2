#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <assert.h>
static atomic_int x;
__attribute__((noinline)) int f(void) {
	int prev = 0, cur = 1;
	while (prev != 5) { prev = cur; cur = atomic_fetch_add(&x, 1); }
	return cur;
}
int main(void) { int c = f(); int v = atomic_load(&x); printf("cur=%d x=%d (expect cur=6 x=7)\n", c, v); assert(v == 7); return 0; }
