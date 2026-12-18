// --reduce-locks: workers append to a shared buffer through an uninstrumented
// library routine inside the same mutex. Final string depends on lock order.
#include <mutex>
#include <thread>
#include <string.h>
#include <stdio.h>
#include <assert.h>
extern "C" void lib_append(char *buf, char c);
std::mutex m;
char buf[16];
int main() {
  std::thread a([] { m.lock(); lib_append(buf, 'a'); m.unlock(); });
  std::thread b([] { m.lock(); lib_append(buf, 'b'); m.unlock(); });
  a.join(); b.join();
  fprintf(stderr, "OUT %s\n", buf);
  assert(strcmp(buf, "ba") != 0);   // reachable on Linux
  return 0;
}
