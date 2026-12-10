// EXPECT: -x5 => Number of complete, bug-free executions: 5
// EXPECT: -g => TruSt: complete executions: 1
// EXPECT: -g => TruSt: buggy executions: 0
// FUTEX_WAKE_OP's oparg and cmparg are signed 12-bit fields (they were
// zero-extended, so adding -1 added 4095), and its operation on uaddr2
// must be visible to the program's atomics (it was a plain store from
// libmodel in fuzzing mode, and not done at all in -g).
#include <stdatomic.h>
#include <assert.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint f, g = 5;
int main(){
	long r = syscall(SYS_futex, &f, FUTEX_WAKE_OP_PRIVATE, 1, 1, &g,
			FUTEX_OP(FUTEX_OP_ADD, -1 & 0xfff, FUTEX_OP_CMP_EQ, 5));
	assert(r == 0);	/* no waiters */
	assert(atomic_load(&g) == 4);
	atomic_store(&g, 0xffffffffu);
	syscall(SYS_futex, &f, FUTEX_WAKE_OP_PRIVATE, 1, 1, &g,
			FUTEX_OP(FUTEX_OP_SET, 7, FUTEX_OP_CMP_EQ, -1 & 0xfff));
	assert(atomic_load(&g) == 7);
	atomic_store(&f, 3);
	assert(syscall(SYS_futex, &f, FUTEX_CMP_REQUEUE_PRIVATE, 1, 1, &g, 2) == -1);
	return 0; }
