// gettid()/pthread_self() of model threads: main and two threads that are
// alive at the same time must all have distinct OS thread ids.
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <pthread.h>
#include <thread>
#include <unistd.h>
std::atomic<int> arrived{0};
pid_t tids[3]; pthread_t selfs[3];
static void body(int i) {
  tids[i] = gettid(); selfs[i] = pthread_self();
  arrived.fetch_add(1);
  while (arrived.load() < 2) std::this_thread::yield();  // both alive together
}
int main() {
  tids[2] = gettid(); selfs[2] = pthread_self();
  std::thread a(body, 0), b(body, 1);
  a.join(); b.join();
  printf("gettid main %d a %d b %d; pthread_self equal(a,b)=%d\n", tids[2], tids[0], tids[1], pthread_equal(selfs[0], selfs[1]));
  if (tids[0] == tids[1] || tids[0] == tids[2] || tids[1] == tids[2]) abort();
}
