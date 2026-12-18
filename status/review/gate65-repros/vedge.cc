// Volatile accesses outside ordinary thread bodies: static constructor,
// thread_local destructor, atexit handler, and global destructor.
#include <cstdio>
#include <cstdlib>
#include <thread>
volatile int v;
struct G { G() { v = 1; } ~G() { v = v + 1; } } g;
struct T { ~T() { v = v + 1; } };
thread_local T tl;
static void ae() { v = v + 1; }
int main() {
	atexit(ae);
	std::thread t([] { (void)&tl; v = v + 0; });
	t.join();
	(void)&tl;
	printf("v=%d\n", v);
	return 0;
}
