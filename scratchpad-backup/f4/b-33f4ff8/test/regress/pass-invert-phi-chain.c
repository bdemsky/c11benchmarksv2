/* CDSPass's loop inversion sends the preheader of `while (prev != 5)`
 * straight to the body.  The header phi prev takes cur's header value of
 * the previous iteration (prev = phi [0, pre], [cur, latch]); folding it
 * after the inversion made it read cur's current value, so the loop left
 * one iteration early (x == 6 instead of 7).  Loops in which a header phi
 * feeds a header phi are no longer inverted. */
// EXPECT: -x5 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
static atomic_int x;
__attribute__((noinline)) int f(void) {
	int prev = 0, cur = 1;
	while (prev != 5) { prev = cur; cur = atomic_fetch_add(&x, 1); }
	return cur;
}
int main(void) { int c = f(); int v = atomic_load(&x); assert(v == 7 && c == 6); return 0; }
