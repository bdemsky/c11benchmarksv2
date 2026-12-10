// EXPECT: -x300 => Number of buggy executions: 0
// EXPECT: -x300 => Total executions: 300
// EXPECT: -g => Number of buggy executions: 0
// Two threads call a function with a function-local static whose
// initializer writes a heap object; both then read it.  C++ guarantees the
// initialization happens-before every return of get().
#include <memory>
#include <thread>
#include <cstdio>
struct Obj { long v; explicit Obj(long x) : v(x) {} };
static const std::shared_ptr<Obj>& get() {
  static std::shared_ptr<Obj> instance = std::make_shared<Obj>(42);
  return instance;
}
long r1, r2;
int main() {
  std::thread a([] { r1 = get()->v; });
  std::thread b([] { r2 = get()->v; });
  a.join(); b.join();
  printf("%ld %ld\n", r1, r2);
}
/* (RocksDB bring-up T1: the initialiser's writes raced with the other
 * thread's reads, because __cxa_guard_* synchronise with uninstrumented
 * atomics.) */
