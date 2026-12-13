/* TI-49 minimal repro (C11Tester tool artifact, old CDSPass): the shape of
 * PCSX2's WorkSema::WaitForEmpty (common/Semaphore.cpp:96-104): a CAS loop
 * whose header exits on the failed CAS's old value.  A CDSPass that emits
 * cds_spin_start/cds_spin_block (the one the frozen mtvu harness binary
 * was built with, 2026-12-09; e.g. wt-halide-llvm/build) spin-blocks the
 * waiter after its CAS fails reading -1, although the next iteration
 * returns, and -g reports "Deadlock detected".  Passes that emit
 * cds_spin_enter/cds_spin_exit (lib-next's) do not: 0 buggy.
 *   clang-21 -O1 -g -Xclang -load -Xclang P -fpass-plugin=P casexit.c \
 *     -Iwt-ti46/include -Llib-next -lmodel -lpthread -o casexit
 *   C11TESTER=-g LD_LIBRARY_PATH=lib-next ./casexit */
#include <pthread.h>
#include <stdatomic.h>
static atomic_int st;
static void *sleeper(void *a) { atomic_store(&st, -1); return 0; }
static void *waiter(void *a) {
	int v = atomic_load_explicit(&st, memory_order_acquire);
	while (1) {
		if (v < 0)
			return 0;	/* exits on the failed CAS's old value */
		if (atomic_compare_exchange_weak_explicit(&st, &v, v | 2, memory_order_acquire, memory_order_relaxed))
			break;
	}
	return 0;
}
int main(void) {
	pthread_t a, b;
	pthread_create(&a, 0, sleeper, 0);
	pthread_create(&b, 0, waiter, 0);
	pthread_join(a, 0);
	pthread_join(b, 0);
	return 0;
}
