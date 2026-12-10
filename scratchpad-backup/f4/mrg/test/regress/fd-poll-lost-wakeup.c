// EXPECT: -x300 => Number of buggy executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: [1-9]
// A lost wakeup: the waiter polls an eventfd with no timeout, and the
// waker writes it only if it saw the waiter announce itself.  Fuzzing
// never reported it (poll slept in slices forever, or the run ended with
// the waiter asleep); a poll of modelled descriptors only now blocks.
#include <unistd.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
int e; atomic_int flag, waiting;
void *W(void *a) { atomic_store(&flag, 1);
	if (atomic_load(&waiting)) { uint64_t one = 1; write(e, &one, 8); } return 0; }
int main() { pthread_t t; e = eventfd(0, 0); pthread_create(&t, 0, W, 0);
	if (!atomic_load(&flag)) { atomic_store(&waiting, 1);
		struct pollfd pf = { e, POLLIN, 0 }; poll(&pf, 1, -1); }
	pthread_join(t, 0); return 0; }
