// T5 reproducer (ClickHouse getThreadName/TraceCollector shape): a worker
// thread names itself with prctl(PR_SET_NAME); afterwards the main thread
// reads its own name (prctl(PR_GET_NAME) and pthread_getname_np(pthread_self())).
// Natively main keeps its own name.  Under C11Tester main sees the worker's name.
#include <cstdio>
#include <cstring>
#include <pthread.h>
#include <sys/prctl.h>
#include <thread>
int main() {
  prctl(PR_SET_NAME, "mainthr", 0, 0, 0);
  std::thread t([] { prctl(PR_SET_NAME, "worker", 0, 0, 0); });
  t.join();
  char a[16] = {}, b[16] = {};
  prctl(PR_GET_NAME, a, 0, 0, 0);
  pthread_getname_np(pthread_self(), b, sizeof b);
  printf("main: prctl=%s getname=%s\n", a, b);
  return 0;
}
