// -cds-instrument-plain=false: initialisation of a std::atomic<struct>
#include <atomic>
#include <cassert>
#include <cstdlib>
struct P { int a, b; };
struct Q { std::atomic<P> p; Q(int a, int b) : p(P{a, b}) {} };
__attribute__((noinline)) Q *mkq(void *mem, int a, int b) { return new (mem) Q(a, b); }
int main(int argc, char **) {
	void *mem = malloc(sizeof(Q));
	Q *q = mkq(mem, 1, 2);
	q->p.store(P{3, 4});
	q->~Q();
	q = mkq(mem, argc + 4, 6);          /* object reuse: plain re-initialisation */
	P v = q->p.load();
	assert(v.a == 5 && v.b == 6);
	return 0;
}
